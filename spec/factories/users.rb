# spec/factories/users.rb
FactoryBot.define do
  factory :user do
    association :company

    name { "Eglom" }
    email { Faker::Internet.email }
    password { "123456" }
    password_confirmation { "123456" }
    role { :admin }
  end
end
