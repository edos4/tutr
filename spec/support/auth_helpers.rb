module AuthHelpers
  def auth_headers_for(user)
    token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)

    {
      'ACCEPT' => 'application/json',
      'CONTENT_TYPE' => 'application/json',
      'Authorization' => "Bearer #{token}"
    }
  end
end