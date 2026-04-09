# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2026_04_09_093000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "ai_contents", force: :cascade do |t|
    t.string "cache_key", null: false
    t.integer "content_type", null: false
    t.text "body", null: false
    t.datetime "generated_at"
    t.string "model_used"
    t.integer "tokens_used"
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cache_key"], name: "index_ai_contents_on_cache_key", unique: true
  end

  create_table "ai_model_settings", force: :cascade do |t|
    t.integer "provider", null: false
    t.string "model_name", null: false
    t.string "base_url"
    t.boolean "active", default: false, null: false
    t.integer "environment", null: false
    t.bigint "updated_by_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["environment"], name: "index_ai_model_settings_on_active_environment", unique: true, where: "(active = true)"
    t.index ["updated_by_id"], name: "index_ai_model_settings_on_updated_by_id"
  end

  create_table "ai_tutor_logs", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "lesson_id"
    t.text "prompt", null: false
    t.text "response"
    t.integer "tokens_used"
    t.integer "status", default: 0, null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["lesson_id"], name: "index_ai_tutor_logs_on_lesson_id"
    t.index ["user_id", "created_at"], name: "index_ai_tutor_logs_on_user_id_and_created_at"
    t.index ["user_id"], name: "index_ai_tutor_logs_on_user_id"
  end

  create_table "answers", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "question_id", null: false
    t.bigint "choice_id"
    t.string "answer_text"
    t.boolean "is_correct", null: false
    t.datetime "answered_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["choice_id"], name: "index_answers_on_choice_id"
    t.index ["question_id"], name: "index_answers_on_question_id"
    t.index ["user_id", "question_id"], name: "index_answers_on_user_id_and_question_id"
    t.index ["user_id"], name: "index_answers_on_user_id"
  end

  create_table "certificates", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "course_id", null: false
    t.datetime "issued_at"
    t.string "certificate_uid", null: false
    t.string "verification_url"
    t.string "provider", null: false
    t.string "provider_certificate_id"
    t.integer "status", default: 0, null: false
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["certificate_uid"], name: "index_certificates_on_certificate_uid", unique: true
    t.index ["course_id"], name: "index_certificates_on_course_id"
    t.index ["user_id", "course_id"], name: "index_certificates_on_user_id_and_course_id", unique: true
    t.index ["user_id"], name: "index_certificates_on_user_id"
  end

  create_table "choices", force: :cascade do |t|
    t.bigint "question_id", null: false
    t.text "body", null: false
    t.boolean "is_correct", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["question_id"], name: "index_choices_on_question_id"
  end

  create_table "coding_questions", force: :cascade do |t|
    t.bigint "lesson_id", null: false
    t.text "prompt", null: false
    t.text "expected_output", null: false
    t.integer "validation_type", null: false
    t.string "language", default: "ruby", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["lesson_id"], name: "index_coding_questions_on_lesson_id"
  end

  create_table "course_modules", force: :cascade do |t|
    t.bigint "course_id", null: false
    t.string "title", null: false
    t.text "description"
    t.integer "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["course_id", "position"], name: "index_course_modules_on_course_id_and_position", unique: true
    t.index ["course_id"], name: "index_course_modules_on_course_id"
  end

  create_table "course_purchases", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "course_id", null: false
    t.integer "amount_cents"
    t.string "provider", null: false
    t.string "provider_payment_id"
    t.datetime "purchased_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["course_id"], name: "index_course_purchases_on_course_id"
    t.index ["provider_payment_id"], name: "index_course_purchases_on_provider_payment_id", unique: true
    t.index ["user_id", "course_id"], name: "index_course_purchases_on_user_id_and_course_id", unique: true
    t.index ["user_id"], name: "index_course_purchases_on_user_id"
  end

  create_table "courses", force: :cascade do |t|
    t.string "title", null: false
    t.text "description", null: false
    t.text "outcome", null: false
    t.integer "target_goal", null: false
    t.integer "difficulty", null: false
    t.integer "duration_days", null: false
    t.boolean "published", default: false, null: false
    t.bigint "created_by_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "generation_status", default: 0, null: false
    t.integer "enrollments_count", default: 0, null: false
    t.text "course_content", null: false
    t.index ["created_by_id"], name: "index_courses_on_created_by_id"
    t.index ["difficulty"], name: "index_courses_on_difficulty"
    t.index ["generation_status"], name: "index_courses_on_generation_status"
    t.index ["published"], name: "index_courses_on_published"
    t.index ["target_goal"], name: "index_courses_on_target_goal"
  end

  create_table "difficulty_adjustments", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "lesson_id", null: false
    t.string "original_difficulty", null: false
    t.string "adjusted_difficulty", null: false
    t.string "reason", null: false
    t.datetime "adjusted_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["lesson_id"], name: "index_difficulty_adjustments_on_lesson_id"
    t.index ["user_id"], name: "index_difficulty_adjustments_on_user_id"
  end

  create_table "enrollments", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "course_id", null: false
    t.integer "goal", null: false
    t.datetime "enrolled_at", null: false
    t.integer "status", default: 0, null: false
    t.boolean "paid", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "behind_schedule", default: false, null: false
    t.index ["course_id"], name: "index_enrollments_on_course_id"
    t.index ["user_id", "course_id"], name: "index_enrollments_on_user_id_and_course_id", unique: true
    t.index ["user_id", "status"], name: "index_enrollments_on_user_id_and_status"
    t.index ["user_id"], name: "index_enrollments_on_user_id"
  end

  create_table "lesson_progresses", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "lesson_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "started_at"
    t.datetime "completed_at"
    t.datetime "due_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["lesson_id"], name: "index_lesson_progresses_on_lesson_id"
    t.index ["user_id", "lesson_id"], name: "index_lesson_progresses_on_user_id_and_lesson_id", unique: true
    t.index ["user_id", "status"], name: "index_lesson_progresses_on_user_id_and_status"
    t.index ["user_id"], name: "index_lesson_progresses_on_user_id"
  end

  create_table "lessons", force: :cascade do |t|
    t.bigint "module_id", null: false
    t.string "title", null: false
    t.text "body"
    t.integer "position", null: false
    t.boolean "is_preview", default: false, null: false
    t.integer "due_offset_days"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "questions_count", default: 0, null: false
    t.index ["module_id", "position"], name: "index_lessons_on_module_id_and_position", unique: true
    t.index ["module_id"], name: "index_lessons_on_module_id"
  end

  create_table "payment_gateway_settings", force: :cascade do |t|
    t.string "tenant_key", default: "default", null: false
    t.integer "provider", null: false
    t.boolean "active", default: false, null: false
    t.integer "environment", null: false
    t.string "public_key"
    t.string "secret_key"
    t.string "webhook_secret"
    t.jsonb "metadata", default: {}, null: false
    t.bigint "updated_by_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_key", "environment", "active"], name: "index_payment_gateway_settings_on_active_scope", unique: true, where: "(active = true)"
    t.index ["tenant_key", "environment", "provider"], name: "index_payment_gateway_settings_on_scope_and_provider", unique: true
    t.index ["updated_by_id"], name: "index_payment_gateway_settings_on_updated_by_id"
  end

  create_table "payments", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "subscription_id"
    t.integer "amount_cents", null: false
    t.string "currency", default: "usd", null: false
    t.integer "status", default: 0, null: false
    t.string "provider", null: false
    t.string "provider_payment_id"
    t.datetime "paid_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider_payment_id"], name: "index_payments_on_provider_payment_id", unique: true
    t.index ["subscription_id"], name: "index_payments_on_subscription_id"
    t.index ["user_id"], name: "index_payments_on_user_id"
  end

  create_table "questions", force: :cascade do |t|
    t.bigint "lesson_id", null: false
    t.text "body", null: false
    t.integer "question_type", null: false
    t.string "topic", null: false
    t.integer "position"
    t.text "explanation"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["lesson_id"], name: "index_questions_on_lesson_id"
    t.index ["topic"], name: "index_questions_on_topic"
  end

  create_table "skill_profiles", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.jsonb "skill_data", default: {}, null: false
    t.integer "overall_level", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_skill_profiles_on_user_id", unique: true
  end

  create_table "solid_queue_blocked_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.string "concurrency_key", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.index ["concurrency_key", "priority", "job_id"], name: "index_solid_queue_blocked_executions_for_release"
    t.index ["expires_at", "concurrency_key"], name: "index_solid_queue_blocked_executions_for_maintenance"
    t.index ["job_id"], name: "index_solid_queue_blocked_executions_on_job_id", unique: true
  end

  create_table "solid_queue_claimed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "process_id"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_claimed_executions_on_job_id", unique: true
    t.index ["process_id", "job_id"], name: "index_solid_queue_claimed_executions_on_process_id_and_job_id"
  end

  create_table "solid_queue_failed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.text "error"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_failed_executions_on_job_id", unique: true
  end

  create_table "solid_queue_jobs", force: :cascade do |t|
    t.string "queue_name", null: false
    t.string "class_name", null: false
    t.text "arguments"
    t.integer "priority", default: 0, null: false
    t.string "active_job_id"
    t.datetime "scheduled_at"
    t.datetime "finished_at"
    t.string "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["class_name"], name: "index_solid_queue_jobs_on_class_name"
    t.index ["finished_at"], name: "index_solid_queue_jobs_on_finished_at"
    t.index ["queue_name", "finished_at"], name: "index_solid_queue_jobs_for_filtering"
    t.index ["scheduled_at", "finished_at"], name: "index_solid_queue_jobs_for_alerting"
  end

  create_table "solid_queue_pauses", force: :cascade do |t|
    t.string "queue_name", null: false
    t.datetime "created_at", null: false
    t.index ["queue_name"], name: "index_solid_queue_pauses_on_queue_name", unique: true
  end

  create_table "solid_queue_processes", force: :cascade do |t|
    t.string "kind", null: false
    t.datetime "last_heartbeat_at", null: false
    t.bigint "supervisor_id"
    t.integer "pid", null: false
    t.string "hostname"
    t.text "metadata"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.index ["last_heartbeat_at"], name: "index_solid_queue_processes_on_last_heartbeat_at"
    t.index ["name", "supervisor_id"], name: "index_solid_queue_processes_on_name_and_supervisor_id", unique: true
    t.index ["supervisor_id"], name: "index_solid_queue_processes_on_supervisor_id"
  end

  create_table "solid_queue_ready_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_ready_executions_on_job_id", unique: true
    t.index ["priority", "job_id"], name: "index_solid_queue_poll_all"
    t.index ["queue_name", "priority", "job_id"], name: "index_solid_queue_poll_by_queue"
  end

  create_table "solid_queue_recurring_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "task_key", null: false
    t.datetime "run_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_recurring_executions_on_job_id", unique: true
    t.index ["task_key", "run_at"], name: "index_solid_queue_recurring_executions_on_task_key_and_run_at", unique: true
  end

  create_table "solid_queue_recurring_tasks", force: :cascade do |t|
    t.string "key", null: false
    t.string "schedule", null: false
    t.string "command", limit: 2048
    t.string "class_name"
    t.text "arguments"
    t.string "queue_name"
    t.integer "priority", default: 0
    t.boolean "static", default: true, null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_solid_queue_recurring_tasks_on_key", unique: true
    t.index ["static"], name: "index_solid_queue_recurring_tasks_on_static"
  end

  create_table "solid_queue_scheduled_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "scheduled_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_scheduled_executions_on_job_id", unique: true
    t.index ["scheduled_at", "priority", "job_id"], name: "index_solid_queue_dispatch_all"
  end

  create_table "solid_queue_semaphores", force: :cascade do |t|
    t.string "key", null: false
    t.integer "value", default: 1, null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_solid_queue_semaphores_on_expires_at"
    t.index ["key", "value"], name: "index_solid_queue_semaphores_on_key_and_value"
    t.index ["key"], name: "index_solid_queue_semaphores_on_key", unique: true
  end

  create_table "streaks", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "current_streak", default: 0, null: false
    t.integer "longest_streak", default: 0, null: false
    t.date "last_activity_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_streaks_on_user_id", unique: true
  end

  create_table "student_weaknesses", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "topic", null: false
    t.integer "error_count", default: 0, null: false
    t.datetime "last_triggered_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "error_count"], name: "index_student_weaknesses_on_user_id_and_error_count"
    t.index ["user_id", "topic"], name: "index_student_weaknesses_on_user_id_and_topic", unique: true
    t.index ["user_id"], name: "index_student_weaknesses_on_user_id"
  end

  create_table "subscriptions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "plan", null: false
    t.integer "status", default: 0, null: false
    t.string "provider", null: false
    t.string "provider_subscription_id"
    t.datetime "current_period_start"
    t.datetime "current_period_end"
    t.datetime "canceled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider_subscription_id"], name: "index_subscriptions_on_provider_subscription_id", unique: true
    t.index ["user_id", "status"], name: "index_subscriptions_on_user_id_and_status"
    t.index ["user_id"], name: "index_subscriptions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "role", default: 0, null: false
    t.integer "plan", default: 0, null: false
    t.integer "ai_credits_used", default: 0, null: false
    t.integer "theme_preference", default: 0, null: false
    t.string "jti", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "managed_by_id"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["jti"], name: "index_users_on_jti", unique: true
    t.index ["managed_by_id"], name: "index_users_on_managed_by_id"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "voucher_redemptions", force: :cascade do |t|
    t.bigint "voucher_id", null: false
    t.bigint "user_id", null: false
    t.bigint "enrollment_id", null: false
    t.datetime "redeemed_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["enrollment_id"], name: "index_voucher_redemptions_on_enrollment_id", unique: true
    t.index ["user_id"], name: "index_voucher_redemptions_on_user_id"
    t.index ["voucher_id", "user_id"], name: "index_voucher_redemptions_on_voucher_id_and_user_id", unique: true
    t.index ["voucher_id"], name: "index_voucher_redemptions_on_voucher_id"
  end

  create_table "vouchers", force: :cascade do |t|
    t.bigint "course_id", null: false
    t.bigint "created_by_id", null: false
    t.string "code", null: false
    t.boolean "active", default: true, null: false
    t.integer "max_redemptions"
    t.integer "redemptions_count", default: 0, null: false
    t.datetime "expires_at"
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_vouchers_on_code", unique: true
    t.index ["course_id"], name: "index_vouchers_on_course_id"
    t.index ["created_by_id"], name: "index_vouchers_on_created_by_id"
  end

  add_foreign_key "ai_model_settings", "users", column: "updated_by_id"
  add_foreign_key "ai_tutor_logs", "lessons"
  add_foreign_key "ai_tutor_logs", "users"
  add_foreign_key "answers", "choices"
  add_foreign_key "answers", "questions"
  add_foreign_key "answers", "users"
  add_foreign_key "certificates", "courses"
  add_foreign_key "certificates", "users"
  add_foreign_key "choices", "questions"
  add_foreign_key "coding_questions", "lessons"
  add_foreign_key "course_modules", "courses"
  add_foreign_key "course_purchases", "courses"
  add_foreign_key "course_purchases", "users"
  add_foreign_key "courses", "users", column: "created_by_id"
  add_foreign_key "difficulty_adjustments", "lessons"
  add_foreign_key "difficulty_adjustments", "users"
  add_foreign_key "enrollments", "courses"
  add_foreign_key "enrollments", "users"
  add_foreign_key "lesson_progresses", "lessons"
  add_foreign_key "lesson_progresses", "users"
  add_foreign_key "lessons", "course_modules", column: "module_id"
  add_foreign_key "payment_gateway_settings", "users", column: "updated_by_id"
  add_foreign_key "payments", "subscriptions"
  add_foreign_key "payments", "users"
  add_foreign_key "questions", "lessons"
  add_foreign_key "skill_profiles", "users"
  add_foreign_key "solid_queue_blocked_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_claimed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_failed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "streaks", "users"
  add_foreign_key "student_weaknesses", "users"
  add_foreign_key "subscriptions", "users"
  add_foreign_key "users", "users", column: "managed_by_id"
  add_foreign_key "voucher_redemptions", "enrollments"
  add_foreign_key "voucher_redemptions", "users"
  add_foreign_key "voucher_redemptions", "vouchers"
  add_foreign_key "vouchers", "courses"
  add_foreign_key "vouchers", "users", column: "created_by_id"
end
