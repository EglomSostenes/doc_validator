RSpec.configure do |config|
  config.before(:suite) do
    if ENV['LINT']
      FactoryBot.lint
    end
  end
end
