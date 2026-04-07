class CreateStreaks < ActiveRecord::Migration[8.0]
  def change
    create_table :streaks do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.integer :current_streak, null: false, default: 0
      t.integer :longest_streak, null: false, default: 0
      t.date :last_activity_date

      t.timestamps
    end
  end
end