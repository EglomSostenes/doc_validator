require 'rails_helper'

RSpec.describe Candidate, type: :model do
  subject(:candidate) { build(:candidate) }

  # validações
  it { should validate_presence_of(:company) }
  it { should validate_presence_of(:name) }
  it { should validate_presence_of(:email) }
  it { should validate_presence_of(:phone) }
  it { should validate_presence_of(:desired_role) }

  it { should allow_value("teste@email.com").for(:email) }
  it { should_not allow_value("email_invalido").for(:email) }

  # associações
  it { should belong_to(:company) }
  it { should have_many(:validation_documents).dependent(:destroy) }

  # comportamento real (importante)
  describe "#normalize_role" do
    it "normaliza corretamente os campos" do
      candidate.desired_role = "  dev backend  "
      candidate.valid?

      expect(candidate.desired_role).to eq("Dev Backend")
      expect(candidate.desired_role_normalized).to eq("dev backend")
    end
  end
end
