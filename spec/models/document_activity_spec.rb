require 'rails_helper'

RSpec.describe DocumentActivity, type: :model do
  subject(:activity) { build(:document_activity) }

  # associações
  it { should belong_to(:validation_document) }
  it { should belong_to(:user) }

  # validações
  it { should validate_presence_of(:validation_document) }
  it { should validate_presence_of(:user) }
  it { should validate_presence_of(:action) }

  # enum
  describe "action enum" do
    it "define corretamente" do
      expect(described_class.actions).to eq({
        "created" => "created",
        "approved" => "approved",
        "rejected" => "rejected"
      })
    end

    it "gera métodos com prefix" do
      expect(activity).to respond_to(:action_created?)
      expect(activity).to respond_to(:action_approved?)
      expect(activity).to respond_to(:action_rejected?)
    end
  end

  # comportamento
  describe "reason" do
    it "permite ser nil" do
      activity.reason = nil
      expect(activity).to be_valid
    end

    it "aceita texto" do
      activity.reason = "Documento ilegível"
      expect(activity).to be_valid
    end
  end
end
