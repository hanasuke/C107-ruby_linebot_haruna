require 'rack/contrib'
require 'sinatra/base'
require 'sinatra/json'

require 'line-bot-api'

class BotHaruna < Sinatra::Base
  register Sinatra::Reloader
  set :json_encoder, JSON
  set :host_authorization, { permitted_hosts: [] }

  helpers do
    def get_user_profile(user_id)
      @line_client.get_profile(user_id: user_id)
    end
  end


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

    events.each do |event|
      case event.source
      when Line::Bot::V2::Webhook::UserSource
        personal_chat_handler(event)
      when Line::Bot::V2::Webhook::GroupSource
        group_chat_handler(event)
      end
    end
    return 200
  end

  def personal_chat_handler(event)
    case event.message
    when Line::Bot::V2::Webhook::TextMessageContent
      user_id = event.source.user_id
      user_profile = get_user_profile(user_id)

      # mark as read
      @line_client.mark_messages_as_read_by_token(
        mark_messages_as_read_by_token_request: Line::Bot::V2::MessagingApi::MarkMessagesAsReadByTokenRequest.new(
          mark_as_read_token: event.message.mark_as_read_token
        )
      )

      reply = Line::Bot::V2::MessagingApi::ReplyMessageRequest.new(
        reply_token: event.reply_token,
        messages: [
          Line::Bot::V2::MessagingApi::TextMessage.new(
              text: "#{user_profile.display_name}さんは「#{event.message.text}」といいました"
            )
          ]
        )
        @line_client.reply_message(reply_message_request: reply)

    when Line::Bot::V2::Webhook::StickerMessageContent
      # mark as read
      @line_client.mark_messages_as_read_by_token(
        mark_messages_as_read_by_token_request: Line::Bot::V2::MessagingApi::MarkMessagesAsReadByTokenRequest.new(
          mark_as_read_token: event.message.mark_as_read_token
        )
      )

      reply = Line::Bot::V2::MessagingApi::ReplyMessageRequest.new(
        reply_token: event.reply_token,
        messages: [
          Line::Bot::V2::MessagingApi::TextMessage.new(
            text: "スタンプありがとう!"
          ),
          Line::Bot::V2::MessagingApi::StickerMessage.new(
            package_id: 6325,
            sticker_id: Random.rand(10979904..10979927)
          )
        ]
      )
      @line_client.reply_message(reply_message_request: reply)
    end
  end

  def group_chat_handler(event)
    case event
    when Line::Bot::V2::Webhook::MemberJoinedEvent
      joined_member_names = event.joined.members.map do |member|
        get_user_profile(member.user_id).display_name
      end

      welcome_messages = joined_member_names.map do |name|
        {
          type: "textV2",
          text: "LINEをやってる {clap} #{name}!",
          substitution: {
            clap: {
              type: "emoji",
              product_id: "5ac22a8c031a6752fb806d66",
              emoji_id: "072"
            }
          }
        }
      end

      reply = Line::Bot::V2::MessagingApi::ReplyMessageRequest.new(
        reply_token: event.reply_token,
        messages: welcome_messages
      )
      @line_client.reply_message(reply_message_request: reply)
    end
  end
end
