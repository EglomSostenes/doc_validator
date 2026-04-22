module OutboxConfig
  def self.direct_publish_enabled?
    ActiveModel::Type::Boolean.new.cast(ENV.fetch("RAILS_DIRECT_PUBLISH", false)) == true
  end
end
