require 'rails_helper'

RSpec.describe User, type: :model do
  subject(:user) { build(:user) }

  # associações
  it { should belong_to(:company) }

  # validações
  it { should validate_presence_of(:name) }
  it { should validate_presence_of(:role) }
  it { should validate_presence_of(:company) }

  # email (devise já valida, mas garantimos comportamento mínimo)
  it { should allow_value("teste@email.com").for(:email) }
  it { should_not allow_value("email_invalido").for(:email) }

  # enum
  describe "role enum" do
    it "define os valores corretamente" do
      expect(described_class.roles).to eq({ "admin" => 0, "analyst" => 1 })
    end

    it "gera métodos com prefix" do
      expect(user).to respond_to(:role_admin?)
      expect(user).to respond_to(:role_analyst?)
    end

    it "permite troca de role" do
      user.role = :analyst
      expect(user.role).to eq("analyst")
      expect(user.role_analyst?).to be(true)
    end
  end
end
