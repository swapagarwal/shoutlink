require 'spec_helper'

RSpec.describe 'shoutlink API' do
  it 'creates and views a short link' do
    post '/api/create', url: 'https://example.com/articles/1'

    expect(last_response.status).to eq(201)
    id = last_response.body

    get "/api/view/#{id}"

    expect(last_response).to be_ok
    expect(last_response.body).to eq('https://example.com/articles/1')
  end

  it 'redirects to a stored URL' do
    Link.create(id: 'blue-bird', original: 'https://example.com/page')

    get '/api/open/blue-bird'

    expect(last_response.status).to eq(301)
    expect(last_response.location).to eq('https://example.com/page')
  end

  it 'returns not found for unknown short links' do
    get '/api/view/missing-link'

    expect(last_response.status).to eq(404)
  end

  it 'rejects invalid URLs' do
    post '/api/create', url: 'not-a-url'

    expect(last_response.status).to eq(422)
  end

  it 'requires a password when viewing protected links' do
    post '/api/create', url: 'https://example.com/private', password: 'secret'
    id = last_response.body

    get "/api/view/#{id}"
    expect(last_response.status).to eq(401)

    get "/api/view/#{id}", password: 'secret'
    expect(last_response).to be_ok
    expect(last_response.body).to eq('https://example.com/private')
  end
end
