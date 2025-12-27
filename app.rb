require 'rack/contrib'
require 'sinatra/base'
require 'sinatra/json'

require 'line-bot-api'

class BotHaruna < Sinatra::Base
  set :json_encoder, JSON
  set :host_authorization, { permitted_hosts: [] }


  def initialize
    super
    @line_client ||= Line::Bot::V2::MessagingApi::ApiClient.new(
      channel_access_token: ENV.fetch("LINE_CHANNEL_TOKEN")
    )

    @line_parser ||= Line::Bot::V2::WebhookParser.new(channel_secret: ENV.fetch("LINE_CHANNEL_SECRET"))

  end

  get '/' do
    return [200, json({msg: "hello, sinatra!"})]
  end

  post '/callback' do
    signature = request.env['HTTP_X_LINE_SIGNATURE']
    body = request.body.read

    begin
      events = @line_parser.parse(body: body, signature: signature)
    rescue Line::Bot::V2::WebhookParser::InvalidSignatureError
      halt 400
    end

    p events
    return 200
  end
end
