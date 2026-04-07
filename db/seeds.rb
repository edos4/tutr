password = "Password123!"

users = {
	super_admin: User.find_or_initialize_by(email: "super_admin@tutr.test"),
	admin: User.find_or_initialize_by(email: "admin@tutr.test"),
	teacher: User.find_or_initialize_by(email: "teacher@tutr.test"),
	student_one: User.find_or_initialize_by(email: "student1@tutr.test"),
	student_two: User.find_or_initialize_by(email: "student2@tutr.test")
}

users[:super_admin].update!(password: password, password_confirmation: password, role: :super_admin, plan: :enterprise)
users[:admin].update!(password: password, password_confirmation: password, role: :admin, plan: :pro, managed_by: users[:super_admin])
users[:teacher].update!(password: password, password_confirmation: password, role: :teacher, plan: :pro, managed_by: users[:admin])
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

payment_gateway_settings = [
	{
		tenant_key: 'default',
		provider: :stripe,
		environment: :development,
		active: true,
		public_key: ENV.fetch('STRIPE_PUBLIC_KEY', 'pk_test_default'),
		secret_key: ENV.fetch('STRIPE_SECRET_KEY', 'sk_test_default'),
		webhook_secret: ENV.fetch('STRIPE_WEBHOOK_SECRET', 'whsec_default'),
		metadata: { label: 'Stripe default' },
		updated_by: users[:super_admin]
	},
	{
		tenant_key: 'default',
		provider: :paymongo,
		environment: :development,
		active: false,
		public_key: ENV.fetch('PAYMONGO_PUBLIC_KEY', 'pk_test_paymongo'),
		secret_key: ENV.fetch('PAYMONGO_SECRET_KEY', 'sk_test_paymongo'),
		webhook_secret: ENV.fetch('PAYMONGO_WEBHOOK_SECRET', 'whsk_test_paymongo'),
		metadata: { region: 'ph' },
		updated_by: users[:super_admin]
	},
	{
		tenant_key: 'default',
		provider: :stripe,
		environment: :production,
		active: true,
		public_key: ENV.fetch('STRIPE_PUBLIC_KEY', 'pk_live_default'),
		secret_key: ENV.fetch('STRIPE_SECRET_KEY', 'sk_live_default'),
		webhook_secret: ENV.fetch('STRIPE_WEBHOOK_SECRET', 'whsec_live_default'),
		metadata: { label: 'Stripe production' },
		updated_by: users[:super_admin]
	},
	{
		tenant_key: 'default',
		provider: :paymongo,
		environment: :production,
		active: false,
		public_key: ENV.fetch('PAYMONGO_PUBLIC_KEY', 'pk_live_paymongo'),
		secret_key: ENV.fetch('PAYMONGO_SECRET_KEY', 'sk_live_paymongo'),
		webhook_secret: ENV.fetch('PAYMONGO_WEBHOOK_SECRET', 'whsk_live_paymongo'),
		metadata: { region: 'ph' },
		updated_by: users[:super_admin]
	}
]

payment_gateway_settings.each do |attributes|
	setting = PaymentGatewaySetting.find_or_initialize_by(
		tenant_key: attributes[:tenant_key],
		provider: PaymentGatewaySetting.providers.fetch(attributes[:provider].to_s),
		environment: PaymentGatewaySetting.environments.fetch(attributes[:environment].to_s)
	)
	setting.update!(
		active: attributes[:active],
		public_key: attributes[:public_key],
		secret_key: attributes[:secret_key],
		webhook_secret: attributes[:webhook_secret],
		metadata: attributes[:metadata],
		updated_by: attributes[:updated_by]
	)
end

voucher_course = Course.find_by(title: 'Build and Launch a Rails SaaS in 30 Days')
if voucher_course.present?
	Voucher.find_or_initialize_by(code: 'SAAS-SCHOOL-100').update!(
		course: voucher_course,
		created_by: users[:admin],
		active: true,
		max_redemptions: 100,
		expires_at: 3.months.from_now,
		metadata: { campaign: 'school-access' }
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

question_templates = {
	build_saas: [
		{
			body: 'Which choice best keeps an MVP aligned with a launch outcome?',
			topic: 'MVP Scoping',
			explanation: 'The right choice protects the launch outcome by prioritizing the shortest path to validated value.',
			choices: [
				['Ship the minimum feature set that proves the core value', true],
				['Build every nice-to-have feature before launch', false],
				['Delay talking to users until after scaling', false],
				['Optimize infrastructure before validating demand', false]
			]
		},
		{
			body: 'What metric most clearly shows early product activation?',
			topic: 'Activation',
			explanation: 'Activation should measure the first meaningful user outcome, not vanity traffic.',
			choices: [
				['A user completes the core workflow successfully', true],
				['A visitor loads the homepage once', false],
				['A teammate likes the UI in review', false],
				['The code coverage percentage increases', false]
			]
		}
	],
	get_job: [
		{
			body: 'Which portfolio signal matters most to a hiring manager?',
			topic: 'Portfolio Strategy',
			explanation: 'Hiring managers care about evidence that you can build and explain meaningful work.',
			choices: [
				['A shipped feature with clear tests and tradeoff explanations', true],
				['A long list of unfinished tutorial repos', false],
				['A resume without project links', false],
				['A color theme copied from another product', false]
			]
		},
		{
			body: 'What makes a strong project walkthrough in an interview?',
			topic: 'Interview Communication',
			explanation: 'A strong walkthrough ties the problem, design, implementation, and tradeoffs together.',
			choices: [
				['Explaining the problem, solution, and tradeoffs using your own code', true],
				['Reading every file in the repo line by line', false],
				['Avoiding discussion of constraints or mistakes', false],
				['Only talking about frameworks you want to learn later', false]
			]
		}
	],
	earn_income: [
		{
			body: 'What protects freelance project margins most effectively?',
			topic: 'Scope Control',
			explanation: 'Clear scope boundaries and acceptance criteria reduce unpaid expansion during delivery.',
			choices: [
				['Defining scope and acceptance criteria before implementation', true],
				['Promising unlimited revisions to win trust', false],
				['Skipping milestone check-ins', false],
				['Starting build work before understanding the client goal', false]
			]
		},
		{
			body: 'What should a proposal emphasize first?',
			topic: 'Client Proposals',
			explanation: 'Clients buy outcomes and clarity, not a raw list of technologies.',
			choices: [
				['The outcome, timeline, and delivery boundaries', true],
				['Every gem you have ever used', false],
				['Unbounded custom work with no milestones', false],
				['A vague promise to figure things out later', false]
			]
		}
	]
}

code_output_templates = {
	build_saas: {
		question_body: 'What does this Ruby code output when it prioritizes the first launch task?',
		topic: 'Ruby Output',
		explanation: 'The exact printed string should match the deterministic program output.',
		prompt: "task = ['launch', 'refine'].first\nputs task.upcase",
		expected_output: 'LAUNCH',
		validation_type: :exact_match
	},
	get_job: {
		question_body: 'What does this Ruby snippet print for a portfolio milestone count?',
		topic: 'Ruby Output',
		explanation: 'The output is deterministic because the array length is fixed.',
		prompt: "milestones = %w[project tests writeup]\nputs milestones.length",
		expected_output: '3',
		validation_type: :exact_match
	},
	earn_income: {
		question_body: 'What will this Ruby code print when checking for a signed proposal?',
		topic: 'Ruby Output',
		explanation: 'The code prints the explicit branch result for a signed proposal.',
		prompt: "signed = true\nputs signed ? 'ready' : 'wait'",
		expected_output: 'ready',
		validation_type: :exact_match
	}
}

Course.includes(course_modules: :lessons).find_each do |course|
	templates = question_templates.fetch(course.target_goal.to_sym)
	code_template = code_output_templates.fetch(course.target_goal.to_sym)

	course.course_modules.each do |course_module|
		course_module.lessons.each do |lesson|
			templates.each.with_index(1) do |template, index|
				question = lesson.questions.find_or_initialize_by(body: template[:body])
				question.assign_attributes(
					question_type: :mcq,
					topic: template[:topic],
					explanation: template[:explanation],
					position: index
				)
				question.choices.destroy_all if question.persisted?
				question.choices.target.clear

				template[:choices].each do |choice_body, is_correct|
					question.choices.build(body: choice_body, is_correct: is_correct)
				end

				question.save!
			end
		end

		code_lesson = course_module.lessons.first
		next unless code_lesson

		question = code_lesson.questions.find_or_initialize_by(body: code_template[:question_body])
		question.update!(
			question_type: :code_output,
			topic: code_template[:topic],
			explanation: code_template[:explanation],
			position: code_lesson.questions.maximum(:position).to_i + (question.persisted? ? 0 : 1)
		)

		coding_question = code_lesson.coding_questions.find_or_initialize_by(prompt: code_template[:prompt])
		coding_question.update!(
			expected_output: code_template[:expected_output],
			validation_type: code_template[:validation_type],
			language: 'ruby'
		)
	end
end

enrollment_configs = [
	{ user: users[:student_one], course_title: 'Build and Launch a Rails SaaS in 30 Days', goal: :build_saas, paid: false, status: :active },
	{ user: users[:student_one], course_title: 'Become Job-Ready as a Ruby on Rails Developer', goal: :get_job, paid: true, status: :active },
	{ user: users[:student_two], course_title: 'Build and Launch a Rails SaaS in 30 Days', goal: :build_saas, paid: true, status: :paused },
	{ user: users[:student_two], course_title: 'Become Job-Ready as a Ruby on Rails Developer', goal: :get_job, paid: false, status: :active }
]

enrollment_configs.each do |config|
	course = Course.find_by!(title: config[:course_title])
	enrollment = Enrollment.find_or_initialize_by(user: config[:user], course: course)
	enrollment.update!(
		goal: config[:goal],
		enrolled_at: enrollment.enrolled_at || Time.current,
		status: config[:status],
		paid: config[:paid]
	)
end

progress_updates = [
	{
		user: users[:student_one],
		course_title: 'Build and Launch a Rails SaaS in 30 Days',
		lessons: [
			{ position: 1, status: :completed, completed_days_ago: 5 },
			{ position: 2, status: :in_progress, started_days_ago: 2 },
			{ position: 3, status: :not_started, due_days_ago: 1 }
		]
	},
	{
		user: users[:student_two],
		course_title: 'Become Job-Ready as a Ruby on Rails Developer',
		lessons: [
			{ position: 1, status: :completed, completed_days_ago: 7 },
			{ position: 2, status: :completed, completed_days_ago: 4 },
			{ position: 3, status: :skipped, due_days_ago: 2 }
		]
	}
]

progress_updates.each do |config|
	course = Course.find_by!(title: config[:course_title])
	config[:lessons].each do |lesson_config|
		lesson = course.lessons.find_by!(position: lesson_config[:position])
		enrollment = Enrollment.find_by!(user: config[:user], course: course)
		progress = LessonProgress.find_or_initialize_by(user: config[:user], lesson: lesson)
		progress.status = lesson_config[:status]
		progress.started_at = lesson_config[:started_days_ago] ? lesson_config[:started_days_ago].days.ago : progress.started_at || enrollment.enrolled_at
		progress.completed_at = lesson_config[:completed_days_ago]&.days&.ago
		progress.due_at = lesson_config[:due_days_ago] ? lesson_config[:due_days_ago].days.ago : progress.due_at || Progress::Initializer.due_at_for(enrollment.enrolled_at, lesson)
		progress.save!
	end
end

weakness_configs = [
	{ user: users[:student_one], topic: 'Active Record Associations', error_count: 3, last_triggered_at: 2.hours.ago },
	{ user: users[:student_one], topic: 'Routing Basics', error_count: 1, last_triggered_at: 1.day.ago },
	{ user: users[:student_two], topic: 'Ruby Enumerables', error_count: 3, last_triggered_at: 3.hours.ago }
]

weakness_configs.each do |config|
	weakness = StudentWeakness.find_or_initialize_by(user: config[:user], topic: config[:topic])
	weakness.update!(error_count: config[:error_count], last_triggered_at: config[:last_triggered_at])
end

remediation_payloads = [
	{
		user: users[:student_one],
		topic: 'Active Record Associations',
		error_count: 3,
		body: {
			topic: 'Active Record Associations',
			explanation: 'Associations describe how models relate and who owns the foreign key.',
			examples: ['A User has_many courses.', 'A Course belongs_to a creator user.'],
			practice_questions: ['Which model stores the foreign key for belongs_to?', 'When should inverse_of be added?']
		}.to_json
	},
	{
		user: users[:student_two],
		topic: 'Ruby Enumerables',
		error_count: 3,
		body: {
			topic: 'Ruby Enumerables',
			explanation: 'Enumerable methods transform collections without manual loops.',
			examples: ['Use map to transform values.', 'Use select to filter arrays.'],
			practice_questions: ['What does map return?', 'When should you use each instead of select?']
		}.to_json
	}
]

remediation_payloads.each do |config|
	cache_key = Ai::RemediationEngine.cache_key_for(user_id: config[:user].id, topic: config[:topic], error_count: config[:error_count])
	ai_content = AiContent.find_or_initialize_by(cache_key: cache_key)
	ai_content.update!(
		content_type: :remediation,
		body: config[:body],
		generated_at: Time.current,
		model_used: 'seeded-remediation',
		tokens_used: 0,
		metadata: { user_id: config[:user].id, topic: config[:topic], error_count: config[:error_count] }
	)
end

enrollment_one = Enrollment.find_by!(user: users[:student_one], course: Course.find_by!(title: 'Build and Launch a Rails SaaS in 30 Days'))
enrollment_two = Enrollment.find_by!(user: users[:student_two], course: Course.find_by!(title: 'Become Job-Ready as a Ruby on Rails Developer'))

enrollment_one.update!(enrolled_at: 12.days.ago, behind_schedule: false)
enrollment_two.update!(enrolled_at: 9.days.ago, behind_schedule: false)

LessonProgress.where(user: enrollment_one.user, lesson: enrollment_one.course.lessons).find_each do |progress|
	progress.update!(due_at: Accountability::DeadlineCalculator.new(enrollment: enrollment_one, lesson: progress.lesson).call)
end

LessonProgress.where(user: enrollment_two.user, lesson: enrollment_two.course.lessons).find_each do |progress|
	progress.update!(due_at: Accountability::DeadlineCalculator.new(enrollment: enrollment_two, lesson: progress.lesson).call)
end

create_or_update_streak = lambda do |user:, current_streak:, longest_streak:, last_activity_date:|
	streak = Streak.find_or_initialize_by(user: user)
	streak.update!(
		current_streak: current_streak,
		longest_streak: longest_streak,
		last_activity_date: last_activity_date
	)
end

create_or_update_streak.call(user: users[:student_one], current_streak: 4, longest_streak: 7, last_activity_date: Date.current)
create_or_update_streak.call(user: users[:student_two], current_streak: 2, longest_streak: 3, last_activity_date: Date.current - 1)

Accountability::ScheduleChecker.new(user: enrollment_one.user, course: enrollment_one.course).call
Accountability::ScheduleChecker.new(user: enrollment_two.user, course: enrollment_two.course).call

published_courses = Course.where(published: true).includes(course_modules: :lessons).order(:id)

20.times do |index|
	student = User.find_or_initialize_by(email: "analytics_student_#{index + 1}@tutr.test")
	student.update!(
		password: password,
		password_confirmation: password,
		role: :student,
		plan: index % 3 == 0 ? :pro : :free,
		theme_preference: index.even? ? :light : :dark,
		ai_credits_used: index % 5
	)

	published_courses.each_with_index do |course, course_index|
		enrollment = Enrollment.find_or_initialize_by(user: student, course: course)
		enrollment.update!(
			goal: course.target_goal,
			enrolled_at: (10 + index + course_index).days.ago,
			status: case index % 4
				when 0 then :active
				when 1 then :completed
				when 2 then :paused
				else :dropped
				end,
			paid: student.pro? || index.odd?,
			behind_schedule: false
		)

		Progress::Initializer.new(enrollment: enrollment).call

		course.lessons.each_with_index do |lesson, lesson_index|
			progress = LessonProgress.find_or_initialize_by(user: student, lesson: lesson)
			progress.status = if lesson_index < 2
				:completed
			elsif lesson_index == 2 && index.even?
				:in_progress
			elsif lesson_index == 3 && index % 5 == 0
				:skipped
			else
				:not_started
			end
			progress.started_at = progress.status == 'not_started' ? nil : enrollment.enrolled_at + lesson_index.days
			progress.completed_at = progress.completed? ? enrollment.enrolled_at + (lesson_index + 1).days : nil
			progress.due_at = Accountability::DeadlineCalculator.new(enrollment: enrollment, lesson: lesson).call
			progress.save!
		end

		Accountability::ScheduleChecker.new(user: student, course: course).call if enrollment.active? || enrollment.completed?
	end

	weakness_topic = index.even? ? 'Active Record Associations' : 'Routing Basics'
	weakness = StudentWeakness.find_or_initialize_by(user: student, topic: weakness_topic)
	weakness.update!(error_count: (index % 4) + 1, last_triggered_at: (index + 1).hours.ago)

	streak = Streak.find_or_initialize_by(user: student)
	streak.update!(current_streak: (index % 6) + 1, longest_streak: (index % 8) + 2, last_activity_date: Date.current - (index % 3))
end

tutor_seed_users = User.where(role: :student).limit(5)
tutor_seed_users.each_with_index do |student, index|
	lesson = Lesson.order(:id).offset(index).first
	next if lesson.nil?

	completed_log = AiTutorLog.find_or_initialize_by(user: student, lesson: lesson, prompt: "How should I think about #{lesson.title}?")
	completed_log.update!(
		response: "Focus on the core outcome, identify the moving parts, and verify your assumptions with a small experiment.",
		tokens_used: 42,
		status: :completed,
		completed_at: Time.current - index.hours
	)

	pending_log = AiTutorLog.find_or_initialize_by(user: student, lesson: lesson, prompt: "What should I review next for #{lesson.title}?")
	pending_log.update!(
		response: nil,
		tokens_used: nil,
		status: :pending,
		completed_at: nil
	)
end

subscription_student = users[:student_one]
subscription = Subscription.find_or_initialize_by(user: subscription_student, provider_subscription_id: 'seed_sub_pro_default')
subscription.update!(
	plan: :pro,
	status: :active,
	provider: 'stripe',
	current_period_start: Time.current.beginning_of_month,
	current_period_end: 1.month.from_now,
	canceled_at: nil
)
	
Payment.find_or_initialize_by(provider_payment_id: 'seed_payment_subscription_1').update!(
	user: subscription_student,
	subscription: subscription,
	amount_cents: 2900,
	currency: 'usd',
	status: :succeeded,
	provider: 'stripe',
	paid_at: Time.current.beginning_of_month + 1.day
)

purchase_course = Course.published.order(:id).second
if purchase_course.present?
	CoursePurchase.find_or_initialize_by(user: users[:student_two], course: purchase_course).update!(
		amount_cents: 9900,
		provider: 'paymongo',
		provider_payment_id: 'seed_course_purchase_1',
		purchased_at: Time.current - 2.days
	)
	Enrollment.find_by(user: users[:student_two], course: purchase_course)&.update!(paid: true)
end

User.where(role: :student).find_each do |student|
	profile = SkillProfile.find_or_initialize_by(user: student)
	profile.update!(
		overall_level: student == users[:student_one] ? :intermediate : :beginner,
		skill_data: {
			'ruby_basics' => {
				'score' => student == users[:student_one] ? 72.0 : 46.0,
				'questions_answered' => 12,
				'last_updated' => Date.current.iso8601
			},
			'activerecord' => {
				'score' => student == users[:student_one] ? 66.0 : 38.0,
				'questions_answered' => 8,
				'last_updated' => Date.current.iso8601
			}
		}
	)
end

adaptive_student = users[:student_two]
adaptive_lesson = Course.find_by!(title: 'Become Job-Ready as a Ruby on Rails Developer').lessons.first
if adaptive_lesson.present?
	DifficultyAdjustment.find_or_initialize_by(user: adaptive_student, lesson: adaptive_lesson).update!(
		original_difficulty: adaptive_lesson.course_module.course.difficulty,
		adjusted_difficulty: 'beginner',
		reason: 'Recent accuracy is below 50% across at least 5 answers',
		adjusted_at: 1.day.ago
	)
end

certificate_course = Course.find_by!(title: 'Become Job-Ready as a Ruby on Rails Developer')
certificate_student = users[:student_two]
certificate = Certificate.find_or_initialize_by(user: certificate_student, course: certificate_course)
certificate.update!(
	provider: 'mock_certifier',
	status: :issued,
	issued_at: 1.day.ago,
	provider_certificate_id: 'seed_cert_1',
	verification_url: 'https://certificates.example.test/verify/seed_cert_1',
	metadata: { seeded: true }
)
# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end
