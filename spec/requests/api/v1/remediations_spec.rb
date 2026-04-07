RSpec.describe 'API V1 Remediations', type: :request do
  let(:student) { create(:user, :student) }
  let(:topic) { 'Routing Basics' }
  let(:encoded_topic) { ERB::Util.url_encode(topic) }

  it 'returns cached remediation content when available' do
    create(:student_weakness, user: student, topic: topic, error_count: 3)
    create(:ai_content,
           cache_key: Ai::RemediationEngine.cache_key_for(user_id: student.id, topic: topic, error_count: 3),
           content_type: :remediation,
           body: { explanation: 'Use named route helpers.' }.to_json,
           model_used: 'gpt-4o-mini')

    get "/api/v1/weaknesses/#{encoded_topic}/remediation", headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(parsed_body.dig('remediation', 'body')).to eq('{"explanation":"Use named route helpers."}')
  end

  it 'returns no content when remediation is not yet generated and not in progress' do
    create(:student_weakness, user: student, topic: topic, error_count: 3)

    get "/api/v1/weaknesses/#{encoded_topic}/remediation", headers: auth_headers_for(student)

    expect(response).to have_http_status(:no_content)
  end

  it 'returns accepted when remediation generation is in progress' do
    create(:student_weakness, user: student, topic: topic, error_count: 3)
    Ai::RemediationEngine.mark_in_progress(user_id: student.id, topic: topic)

    get "/api/v1/weaknesses/#{encoded_topic}/remediation", headers: auth_headers_for(student)

    expect(response).to have_http_status(:accepted)

    Ai::RemediationEngine.clear_in_progress(user_id: student.id, topic: topic)
  end

  it 'returns unauthorized when not signed in' do
    get "/api/v1/weaknesses/#{encoded_topic}/remediation"

    expect(response).to have_http_status(:unauthorized)
  end

  def parsed_body
    JSON.parse(response.body)
  end
end