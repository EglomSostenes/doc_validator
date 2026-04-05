FactoryBot.define do
  factory :outbox_event do
    event_type { "document.created" }
    payload    {
      {
        event:     "document.created",
        timestamp: Time.current.iso8601,
        data: {
          document_id:    1,
          document_type:  "curriculum",
          candidate_id:   1,
          candidate_name: "João Silva",
          company_id:     1,
          actor_email:    "admin@teste.com",
          reason:         nil
        }
      }
    }
    status { :pending }

    trait :published do
      status       { :published }
      published_at { Time.current }
    end

    trait :failed do
      status { :failed }
    end

    trait :approved do
      event_type { "document.approved" }
      payload    {
        {
          event:     "document.approved",
          timestamp: Time.current.iso8601,
          data: {
            document_id:    1,
            document_type:  "curriculum",
            candidate_id:   1,
            candidate_name: "João Silva",
            company_id:     1,
            actor_email:    "admin@teste.com",
            reason:         nil
          }
        }
      }
    end

    trait :rejected do
      event_type { "document.rejected" }
      payload    {
        {
          event:     "document.rejected",
          timestamp: Time.current.iso8601,
          data: {
            document_id:    1,
            document_type:  "curriculum",
            candidate_id:   1,
            candidate_name: "João Silva",
            company_id:     1,
            actor_email:    "admin@teste.com",
            reason:         "Documento ilegível"
          }
        }
      }
    end
  end
end
