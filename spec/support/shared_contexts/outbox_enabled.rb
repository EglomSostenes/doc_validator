RSpec.shared_context "com outbox ativado" do
  before do
    allow(OutboxConfig).to receive(:direct_publish_enabled?).and_return(true)
  end
end
