DataMapper.setup(:default, ENV['DATABASE_URL'] || 'postgres://postgres:postgres@localhost/mydb')

class Link
  include DataMapper::Resource

  property :id         , String, key: true
  property :original   , Text, format: :url, required: true
  property :password   , BCryptHash, required: false
  property :created_at , DateTime
  property :updated_at , DateTime
end

DataMapper.finalize.auto_upgrade!

helpers do
  def h(value)
    Rack::Utils.escape_html(value.to_s)
  end

  def full_url(path)
    uri = request.base_url.dup
    uri << path
  end

  def open_url_for(id, password = nil)
    path = "/api/open/#{id}"
    path << "?#{Rack::Utils.build_query(password: password)}" unless normalized_password(password).nil?
    full_url(path)
  end

  def create_link(url, password = nil)
    begin
      key = Haikunator.haikunate(0)
      link = Link.get(key)
    end until link.nil?

    link = Link.new id: key, original: url, password: normalized_password(password)
    link.save ? link : nil
  end

  def find_link(id, password = nil)
    link = Link.get(id)
    halt 404 if link.nil?
    halt 401 if !link.password.nil? and link.password != normalized_password(password)
    link
  end

  def normalized_password(password)
    password.to_s.empty? ? nil : password
  end

  def search
    find_link(params[:id], params[:password]).original
  end
end

get '/' do
  erb :index, locals: { created: nil, resolved: nil, error: nil }
end

post '/links' do
  link = create_link(params[:url], params[:password])
  if link
    status 201
    erb :index, locals: { created: link, resolved: nil, error: nil }
  else
    status 422
    erb :index, locals: { created: nil, resolved: nil, error: 'Enter a valid URL.' }
  end
end

post '/links/view' do
  link = Link.get(params[:id])
  if link.nil?
    status 404
    erb :index, locals: { created: nil, resolved: nil, error: 'No link exists for that id.' }
  elsif !link.password.nil? and link.password != normalized_password(params[:password])
    status 401
    erb :index, locals: { created: nil, resolved: nil, error: 'Password does not match that shoutlink.' }
  else
    erb :index, locals: { created: nil, resolved: link, error: nil }
  end
end

route :get, :post, '/api/view/:id' do
  search
end

route :get, :post, '/api/open/:id' do
  redirect search, 301
end

route :get, :post, '/api/create' do
  link = create_link(params[:url], params[:password])
  if link
    status 201
    link.id
  else
    halt 422
  end
end

__END__

@@ layout
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>shoutlink</title>
  <style>
    :root {
      color-scheme: light dark;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
      line-height: 1.5;
    }

    body {
      margin: 0;
      background: #f5f7fb;
      color: #172033;
    }

    main {
      max-width: 760px;
      margin: 0 auto;
      padding: 48px 20px;
    }

    h1 {
      margin: 0 0 8px;
      font-size: 2.25rem;
      line-height: 1.1;
    }

    p {
      margin: 0 0 24px;
      color: #5a667a;
    }

    section {
      margin-top: 20px;
      padding: 24px;
      border: 1px solid #d9e0ec;
      border-radius: 8px;
      background: #fff;
    }

    h2 {
      margin: 0 0 16px;
      font-size: 1.125rem;
    }

    label {
      display: block;
      margin: 14px 0 6px;
      font-weight: 600;
    }

    input {
      width: 100%;
      box-sizing: border-box;
      padding: 11px 12px;
      border: 1px solid #b8c2d3;
      border-radius: 6px;
      font: inherit;
    }

    button, a.button {
      display: inline-block;
      margin-top: 16px;
      padding: 10px 14px;
      border: 0;
      border-radius: 6px;
      background: #1663d8;
      color: #fff;
      font: inherit;
      font-weight: 700;
      text-decoration: none;
      cursor: pointer;
    }

    .result, .error {
      margin-top: 20px;
      padding: 14px 16px;
      border-radius: 6px;
    }

    .result {
      border: 1px solid #9bd1ad;
      background: #effaf2;
    }

    .error {
      border: 1px solid #efb1b1;
      background: #fff0f0;
      color: #8f2323;
    }

    code {
      word-break: break-all;
    }
  </style>
</head>
<body>
  <main>
    <%= yield %>
  </main>
</body>
</html>

@@ index
<h1>shoutlink</h1>
<p>Create memorable temporary URLs, then open or inspect them from one page.</p>

<% if error %>
  <div class="error"><%= h(error) %></div>
<% end %>

<section>
  <h2>Shorten a URL</h2>
  <form action="/links" method="post">
    <label for="url">Destination URL</label>
    <input id="url" name="url" type="url" placeholder="https://example.com" required>

    <label for="password">Password, optional</label>
    <input id="password" name="password" type="password" autocomplete="new-password">

    <button type="submit">Create shoutlink</button>
  </form>

  <% if created %>
    <div class="result">
      <strong>Your shoutlink id is <code><%= h(created.id) %></code>.</strong><br>
      Open it with <a href="<%= h(open_url_for(created.id, params[:password])) %>"><%= h(open_url_for(created.id, params[:password])) %></a>
    </div>
  <% end %>
</section>

<section>
  <h2>View a shoutlink</h2>
  <form action="/links/view" method="post">
    <label for="id">Shoutlink id</label>
    <input id="id" name="id" placeholder="blue-bird" required>

    <label for="lookup-password">Password, if required</label>
    <input id="lookup-password" name="password" type="password" autocomplete="current-password">

    <button type="submit">Show destination</button>
  </form>

  <% if resolved %>
    <div class="result">
      <strong>Destination</strong><br>
      <code><%= h(resolved.original) %></code><br>
      <a class="button" href="<%= h(open_url_for(resolved.id, params[:password])) %>">Open link</a>
    </div>
  <% end %>
</section>
