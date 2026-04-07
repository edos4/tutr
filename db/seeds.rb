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
# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end
