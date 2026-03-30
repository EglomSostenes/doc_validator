require 'rails_helper'

RSpec.describe ValidationDocuments::Base do
  let(:user) { create(:user) }
  let(:document) { create(:validation_document) }

  # classe fake para testar o base
  let(:service_class) do
    Class.new(described_class) do
      def initialize(document:, user:, action:, reason: nil)
        @document = document
        @user = user
        @action = action
        @reason = reason
      end

      def call
        transaction do
          log_activity(
            document: document,
            user: user,
            action: action,
            reason: reason
          )
        end
      end

      private

      attr_reader :document, :user, :action, :reason
    end
  end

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
    let(:service_class_with_error) do
      Class.new(described_class) do
        def initialize(document:, user:)
          @document = document
          @user = user
        end

        def call
          transaction do
            log_activity(
              document: document,
              user: user,
              action: "created"
            )
            raise ActiveRecord::Rollback
          end
        end

        private

        attr_reader :document, :user
      end
    end

    it "faz rollback se der erro" do
      expect {
        service_class_with_error.call(
          document: document,
          user: user
        )
      }.not_to change(DocumentActivity, :count)
    end
  end
end
