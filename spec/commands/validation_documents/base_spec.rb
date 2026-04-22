require 'rails_helper'

# Definimos uma classe nomeada para os testes.
# Classes anônimas (Class.new) retornam nil para .name, o que quebra o demodulize no Base.
class FakeValidationService < ValidationDocuments::Base
  def initialize(document:, user:, action:, reason: nil)
    @document = document
    @user = user
    @action = action
    @reason = reason
  end

  def call
    transaction do
      log_activity(
        document: @document,
        user: @user,
        action: @action,
        reason: @reason
      )
      record_outbox!(@document)
    end

    ::OutboxRelayJob.perform_later if OutboxConfig.direct_publish_enabled?

    @document
  end

  private

  attr_reader :document, :user, :action, :reason
end

RSpec.describe ValidationDocuments::Base do
  let(:user) { create(:user) }
  let(:document) { create(:validation_document) }
  let(:service_class) { FakeValidationService }

  describe ".call" do
    it "executa o service e cria activity" do
      expect {
        service_class.call(
          document: document,
          user: user,
          action: "created"
        )
      }.to change(DocumentActivity, :count).by(1)
    end
  end

  describe "#log_activity" do
    it "cria um DocumentActivity corretamente" do
      service_class.call(
        document: document,
        user: user,
        action: "approved",
        reason: "ok"
      )

      activity = document.document_activities.last

      expect(activity.user).to eq(user)
      expect(activity.action).to eq("approved")
      expect(activity.reason).to eq("ok")
    end
  end

  describe "transaction" do
    class FakeServiceWithError < FakeValidationService
      def call
        transaction do
          log_activity(document: @document, user: @user, action: @action)
          raise ActiveRecord::Rollback
        end
      end
    end

    it "faz rollback se der erro" do
      expect {
        # Adicionado o parâmetro action: "created" para bater com o initialize
        FakeServiceWithError.call(document: document, user: user, action: "created")
      }.not_to change(DocumentActivity, :count)
    end
  end

  describe "Outbox Toggle (Infrastructure Switch)" do
    let(:action_params) { { document: document, user: user, action: "approved" } }

    context "quando a publicação direta pelo Rails está ATIVADA" do
      before do
        allow(OutboxConfig).to receive(:direct_publish_enabled?).and_return(true)
      end

      it "enfileira o OutboxRelayJob" do
        expect {
          service_class.call(**action_params)
        }.to have_enqueued_job(OutboxRelayJob)
      end

      it "cria o registro de OutboxEvent no banco" do
        expect {
          service_class.call(**action_params)
        }.to change(OutboxEvent, :count).by(1)
      end
    end

    context "quando a publicação direta pelo Rails está DESATIVADA (Modo Go)" do
      before do
        allow(OutboxConfig).to receive(:direct_publish_enabled?).and_return(false)
      end

      it "NÃO enfileira o OutboxRelayJob" do
        expect {
          service_class.call(**action_params)
        }.not_to have_enqueued_job(OutboxRelayJob)
      end

      it "ainda assim cria o registro de OutboxEvent no banco para o Go ler" do
        expect {
          service_class.call(**action_params)
        }.to change(OutboxEvent, :count).by(1)
      end
    end
  end
end
