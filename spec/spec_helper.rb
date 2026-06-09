ENV['RACK_ENV'] = 'test'
ENV['DATABASE_URL'] ||= 'postgres://localhost/shoutlink_test'

require 'bundler/setup'
Bundler.require(:default, :test)

require_relative '../app'

RSpec.configure do |config|
  config.include Rack::Test::Methods

  config.before(:suite) do
    DataMapper.auto_migrate!
  end

  config.before do
    Link.all.destroy
  end

  def app
    Sinatra::Application
  end
end
