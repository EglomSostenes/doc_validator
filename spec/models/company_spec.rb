require 'rails_helper'
RSpec.describe Company, type: :model do
  subject(:company) { build(:company) }

  # validações
  it { should validate_presence_of(:name) }

  # associações
  it { should have_many(:users) }
  it { should have_many(:candidates) }
end
