require_relative 'lib/shoutlink_validation'

DataMapper.setup(:default, ENV['DATABASE_URL'] || 'postgres://postgres:postgres@localhost/mydb')

class Link
  include DataMapper::Resource

  property :id         , String, key: true
  # Encrypted links are opaque, versioned ciphertext envelopes rather than
  # URLs. Validation happens at the HTTP boundary before either form is stored.
  property :original   , Text, required: true
  property :encrypted  , Boolean, default: false
  property :password   , BCryptHash, required: false
  property :created_at , DateTime
  property :updated_at , DateTime
end

DataMapper.finalize.auto_upgrade!

helpers do
  def find_link
    link = Link.get(params[:id])
    password = params[:password]
    if link.nil?
      halt 404
    end
    if !link.password.nil? and link.password != password
      halt 401
    end
    link
  end

  def valid_public_url?(value)
    ShoutlinkValidation.public_url?(value)
  end

  def valid_encrypted_payload?(value)
    ShoutlinkValidation.encrypted_payload?(value)
  end
end

get '/' do
  erb :index
end

route :get, :post, '/api/view/:id' do
  link = find_link
  content_type 'text/plain'
  headers 'Cache-Control' => 'no-store',
          'X-Shoutlink-Encrypted' => (link.encrypted ? '1' : '0')
  link.original
end

route :get, :post, '/api/open/:id' do
  link = find_link
  if link.encrypted
    content_type 'text/plain'
    halt 409, 'Encrypted links must be decrypted in the Shoutlink web app.'
  end
  redirect link.original, 301
end

route :get, :post, '/api/create' do
  url = params[:url].to_s.strip
  password = params[:password]
  encrypted = params[:encrypted].to_s == 'true'
  valid = encrypted ? valid_encrypted_payload?(url) : valid_public_url?(url)
  halt 422, 'Invalid URL or encrypted payload' unless valid

  begin
    key = Haikunator.haikunate(0)
    link = Link.get(key)
  end until link.nil?
  link = Link.new id: key, original: url, password: password,
                  encrypted: encrypted
  if link.save
    status 201
    key
  else
    halt 422
  end
end
