RSpec.describe AiModelSetting, type: :model do
  subject(:ai_model_setting) { build(:ai_model_setting) }

  it { is_expected.to define_enum_for(:provider).with_values(openai: 0, ollama: 1).backed_by_column_of_type(:integer) }
  it { is_expected.to define_enum_for(:environment).with_values(development: 0, test: 1, staging: 2, production: 3).backed_by_column_of_type(:integer) }

  it 'belongs to updated_by' do
    expect(ai_model_setting.updated_by).to be_a(User)
  end

  it 'validates presence of model_name' do
    ai_model_setting.model_name = nil

    expect(ai_model_setting).not_to be_valid
  end

  it 'allows only one active model per environment' do
    create(:ai_model_setting, :active, environment: :test)

    expect(build(:ai_model_setting, :active, environment: :test)).not_to be_valid
  end
end