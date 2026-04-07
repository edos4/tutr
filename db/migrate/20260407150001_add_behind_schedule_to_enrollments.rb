class AddBehindScheduleToEnrollments < ActiveRecord::Migration[8.0]
  def change
    add_column :enrollments, :behind_schedule, :boolean, null: false, default: false
  end
end