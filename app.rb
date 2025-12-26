require 'rack/contrib'
require 'sinatra/base'
require 'sinatra/json'

class BotHaruna < Sinatra::Base
  set :json_encoder, JSON
  set :host_authorization, { permitted_hosts: [] }


  get '/' do
    return [200, json({msg: "hello, sinatra!"})]
  end
end
