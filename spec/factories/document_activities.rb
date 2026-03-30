# spec/factories/document_activities.rb
FactoryBot.define do
  factory :document_activity do
    association :validation_document
    association :user

    action { :created }
    reason { nil }
  end
end
