# shoutlink

An API to create Heroku-like memorable random names for URLs

Shoutlink can also encrypt the destination in the browser. The server stores
only an authenticated AES-GCM ciphertext; it never receives the passphrase or
plaintext destination. Open `/` to create or decrypt an encrypted link.

#### Shorten a URL

```
/api/create
```

*Parameters*: ```url``` (the original URL to be shortened) and ```password``` (optional)

For client-encrypted links, send the versioned ciphertext as `url` and set
`encrypted=true`. The built-in web app handles this protocol automatically.

*Response*: short memorable id (to be used while retrieving)

#### Get a URL

```
/api/view/:id
```

*Parameters*: password (if required)

*Response*: the original URL that was shortened

The response includes `X-Shoutlink-Encrypted: 1` when its body is an encrypted
payload. Decrypt that body in the client; `/api/open/:id` deliberately refuses
to redirect encrypted links because the server does not have the passphrase.

#### Open a URL

```
/api/open/:id
```

*Parameters*: password (if required)

*Response*: redirect to the original URL that was shortened

### Example

[http://shoutlink.herokuapp.com/api/create?url=http://google.com](http://shoutlink.herokuapp.com/api/create?url=http://google.com)  
[http://shoutlink.herokuapp.com/api/open/blue-bird](http://shoutlink.herokuapp.com/api/open/blue-bird)  
[http://shoutlink.herokuapp.com/api/create?url=http://github.com&password=test](http://shoutlink.herokuapp.com/api/create?url=http://github.com&password=test)  
[http://shoutlink.herokuapp.com/api/view/dawn-cloud?password=test](http://shoutlink.herokuapp.com/api/view/dawn-cloud?password=test)  

### Local Usage

Install PostgreSQL, and create a database using `CREATE DATABASE mydb;`

To start the server, run:

```
bundle install
bundle exec rackup
```

Replace the hostname in the examples with `localhost:9292` for local development.

### Client encryption tests

The encryption module uses the browser Web Crypto API with PBKDF2-SHA-256 and
AES-256-GCM. Its focused tests run with Node.js 20 or newer:

```
node --test test/crypto.test.js
```
