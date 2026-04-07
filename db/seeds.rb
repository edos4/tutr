password = "Password123!"

users = {
	super_admin: User.find_or_initialize_by(email: "super_admin@tutr.test"),
	admin: User.find_or_initialize_by(email: "admin@tutr.test"),
	teacher: User.find_or_initialize_by(email: "teacher@tutr.test"),
	student_one: User.find_or_initialize_by(email: "student1@tutr.test"),
	student_two: User.find_or_initialize_by(email: "student2@tutr.test")
}

users[:super_admin].update!(password: password, password_confirmation: password, role: :super_admin, plan: :enterprise)
users[:admin].update!(password: password, password_confirmation: password, role: :admin, plan: :pro)
users[:teacher].update!(password: password, password_confirmation: password, role: :teacher, plan: :pro)
users[:student_one].update!(password: password, password_confirmation: password, role: :student, plan: :free)
users[:student_two].update!(password: password, password_confirmation: password, role: :student, plan: :free)

[
	{
		title: "Build and Launch a Rails SaaS in 30 Days",
		description: "A production-focused path to shipping a monetizable Rails application.",
		outcome: "A deployed, monetizable Rails SaaS",
		target_goal: :build_saas,
		difficulty: :intermediate,
		duration_days: 30,
		published: true,
		creator: users[:teacher]
	},
	{
		title: "Become Job-Ready as a Ruby on Rails Developer",
		description: "A structured path toward junior developer readiness and portfolio strength.",
		outcome: "A job-ready Rails portfolio and interview preparation plan",
		target_goal: :get_job,
		difficulty: :beginner,
		duration_days: 45,
		published: true,
		creator: users[:admin]
	},
	{
		title: "Start Earning with Rails Freelance Projects",
		description: "A client-outcome curriculum for packaging, pitching, and delivering Rails work.",
		outcome: "A freelance-ready service offer and delivery workflow",
		target_goal: :earn_income,
		difficulty: :advanced,
		duration_days: 21,
		published: false,
		creator: users[:teacher]
	}
].each do |attributes|
	course = Course.find_or_initialize_by(title: attributes[:title])
	course.update!(attributes.except(:creator).merge(created_by_id: attributes[:creator].id))
end

ai_settings = [
	{
		provider: :ollama,
		model_name: ENV.fetch("OLLAMA_MODEL", "gemma4:e4b"),
		base_url: ENV.fetch("OLLAMA_BASE_URL", "http://127.0.0.1:11434"),
		active: true,
		environment: :development,
		updated_by: users[:super_admin]
	},
	{
		provider: :openai,
		model_name: ENV.fetch("OPENAI_MODEL", "gpt-4o"),
		base_url: ENV.fetch("OPENAI_BASE_URL", "https://api.openai.com"),
		active: true,
		environment: :production,
		updated_by: users[:super_admin]
	}
]

ai_settings.each do |attributes|
	setting = AiModelSetting.find_or_initialize_by(environment: AiModelSetting.environments.fetch(attributes[:environment].to_s), provider: AiModelSetting.providers.fetch(attributes[:provider].to_s))
	setting.update!(
		model_name: attributes[:model_name],
		base_url: attributes[:base_url],
		active: attributes[:active],
		updated_by: attributes[:updated_by]
	)
end

fixture_path = Rails.root.join("spec/fixtures/ai_responses/curriculum_response.json")
if fixture_path.exist?
	first_course = Course.find_by!(title: "Build and Launch a Rails SaaS in 30 Days")
	AiContent.find_or_create_by!(cache_key: "curriculum:course:#{first_course.id}:v1") do |record|
		record.content_type = :curriculum
		record.body = fixture_path.read
		record.generated_at = Time.current
		record.model_used = ENV.fetch("OLLAMA_MODEL", "gemma4:e4b")
		record.tokens_used = 512
		record.metadata = { seeded: true }
	end
end

curricula = {
	"Build and Launch a Rails SaaS in 30 Days" => [
		{
			title: "Validate the Outcome",
			description: "Define the market, the promise, and the business constraints before building.",
			lessons: [
				["Choose a narrow market", "Identify one painful, narrow problem and define the audience that will pay for a solution."],
				["Write the transformation promise", "State the before-and-after result your product delivers and the evidence required to prove it."],
				["Map the MVP boundary", "List the minimum features required for a paid launch and cut everything else from the first release."]
			]
		},
		{
			title: "Build the Core Workflow",
			description: "Ship the smallest end-to-end product loop that produces user value.",
			lessons: [
				["Model the primary resource", "Define the central data model and the user action that creates value in the application."],
				["Design the happy path", "Implement the critical path from signup to first successful outcome without branching complexity."],
				["Instrument activation", "Capture the event that proves a new user reached the first meaningful milestone."]
			]
		},
		{
			title: "Launch and Learn",
			description: "Prepare the product for first customers and structured feedback.",
			lessons: [
				["Prepare the launch checklist", "Create a release checklist covering onboarding, billing assumptions, support, and monitoring."],
				["Publish the first landing page", "Write a landing page that sells the outcome, not the feature inventory."],
				["Run the first feedback loop", "Collect objections from early users and turn them into a ranked iteration backlog."]
			]
		}
	],
	"Become Job-Ready as a Ruby on Rails Developer" => [
		{
			title: "Build the Hiring Narrative",
			description: "Translate raw technical effort into signals hiring managers actually trust.",
			lessons: [
				["Pick a target role", "Choose the exact role and team shape you are preparing for so your portfolio aligns with real demand."],
				["Audit your skill gaps", "Compare job descriptions against your current ability and identify the gaps that block interviews."],
				["Define your proof assets", "List the projects, code samples, and stories that will prove you can perform on the job."]
			]
		},
		{
			title: "Ship Portfolio Proof",
			description: "Create evidence that demonstrates delivery, debugging, and product thinking.",
			lessons: [
				["Build a portfolio-ready feature", "Implement a feature that shows data modeling, validation, and clear API design."],
				["Write tests that matter", "Cover the important behavior with model, request, and service specs that explain engineering judgment."],
				["Document delivery decisions", "Write concise notes explaining tradeoffs, architecture choices, and what you would improve next."]
			]
		},
		{
			title: "Convert Interviews",
			description: "Prepare to explain code, tradeoffs, and learning speed under pressure.",
			lessons: [
				["Practice project walkthroughs", "Explain your codebase from problem to deployment in a direct, structured narrative."],
				["Train for technical questions", "Answer Rails, SQL, and testing questions with specific examples from your own work."],
				["Build a follow-up system", "Create a process for outreach, follow-up, and tracking pipeline momentum after interviews."]
			]
		}
	],
	"Start Earning with Rails Freelance Projects" => [
		{
			title: "Package a Clear Offer",
			description: "Turn technical capability into a simple, valuable client-facing service.",
			lessons: [
				["Define the client problem", "Choose a client pain point you can solve repeatedly and faster than generalist competitors."],
				["Create an offer ladder", "Package starter, standard, and premium delivery levels with clear outcomes and limits."],
				["Write a scoping checklist", "Use a checklist to qualify leads and reduce vague projects before they enter your pipeline."]
			]
		},
		{
			title: "Deliver Without Chaos",
			description: "Structure projects so delivery is predictable and profitable.",
			lessons: [
				["Set project milestones", "Break the engagement into milestones tied to client-visible outcomes and payment points."],
				["Build a communication cadence", "Create a weekly reporting process that keeps clients informed and reduces surprise."],
				["Protect the scope", "Use acceptance criteria and change boundaries to defend margins during implementation." ]
			]
		},
		{
			title: "Create Repeatable Demand",
			description: "Build a lightweight system for acquiring and converting the next client.",
			lessons: [
				["Collect proof of results", "Capture testimonials, before-and-after metrics, and screenshots that make selling easier."],
				["Build a referral loop", "Ask for referrals using a specific process immediately after a visible client win."],
				["Standardize proposals", "Create a reusable proposal structure that shortens turnaround time without sounding generic."]
			]
		}
	]
}

Course.find_each do |course|
	modules_data = curricula.fetch(course.title)

	modules_data.each.with_index(1) do |module_data, module_position|
		course_module = course.course_modules.find_or_initialize_by(title: module_data[:title])
		course_module.update!(
			description: module_data[:description],
			position: module_position
		)

		module_data[:lessons].each.with_index(1) do |lesson_data, lesson_position|
			title, body = lesson_data
			lesson = course_module.lessons.find_or_initialize_by(title: title)
			lesson.update!(
				body: body,
				position: lesson_position,
				is_preview: lesson_position == 1,
				due_offset_days: module_position + lesson_position - 1
			)
		end
	end
end
# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end
