# spec/factories/candidates.rb
FactoryBot.define do
  factory :candidate do
    association :company

    name { "João Silva" }
    email { Faker::Internet.email }
    phone { "11999999999" }
    desired_role { "dev backend" }
  end
end
