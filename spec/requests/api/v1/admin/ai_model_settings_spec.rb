RSpec.describe 'API V1 Admin AI Model Settings', type: :request do
  it 'allows super admins to list settings' do
    super_admin = create(:user, :super_admin)
    create(:ai_model_setting, :active, environment: :test)

    get '/api/v1/admin/ai_model_settings', headers: auth_headers_for(super_admin)

    expect(response).to have_http_status(:ok)
    expect(parsed_body.fetch('ai_model_settings')).not_to be_empty
  end

  it 'allows a super admin to activate a setting and deactivates the previous one' do
    super_admin = create(:user, :super_admin)
    active_setting = create(:ai_model_setting, :active, environment: :test)
    inactive_setting = create(:ai_model_setting, environment: :test, active: false)

    patch "/api/v1/admin/ai_model_settings/#{inactive_setting.id}/activate", headers: auth_headers_for(super_admin)

    expect(response).to have_http_status(:ok)
    expect(active_setting.reload.active).to be(false)
    expect(inactive_setting.reload.active).to be(true)
  end

  it 'rejects admins who are not super admins' do
    admin = create(:user, :admin)

    get '/api/v1/admin/ai_model_settings', headers: auth_headers_for(admin)

    expect(response).to have_http_status(:forbidden)
  end

  def parsed_body
    JSON.parse(response.body)
  end
end