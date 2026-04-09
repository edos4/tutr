module Api
  module V1
    class CoursesController < ApplicationController
      before_action :authenticate_user!, except: %i[index show]
      before_action :set_course, only: %i[show update destroy generate]

      def index
        render json: { courses: Course.published.order(:id).map { |course| course_payload(course) } }
      end

      def show
        unless @course.published? || current_user&.can_manage_course?(@course)
          return render_forbidden('You are not authorized to view this course')
        end

        render json: { course: course_payload(@course, include_creator: true, include_curriculum: true) }
      end

      def create
        course = Courses::Creator.new(params: course_params, creator: current_user).call
        render json: { course: course_payload(course, include_creator: true) }, status: :created
      rescue Courses::Creator::NotAuthorizedError => error
        render_forbidden(error.message)
      end

      def update
        course = Courses::Updater.new(course: @course, params: course_params, actor: current_user).call
        render json: { course: course_payload(course, include_creator: true) }, status: :ok
      rescue Courses::Updater::NotAuthorizedError => error
        render_forbidden(error.message)
      end

      def destroy
        unless current_user.can_manage_course?(@course)
          return render_forbidden('You are not authorized to manage this course')
        end

        @course.destroy!
        head :no_content
      end

      def generate
        unless current_user.can_manage_course?(@course)
          return render_forbidden('You are not authorized to generate curriculum for this course')
        end

        @course.update!(generation_status: :pending)
        Ai::GenerateCurriculumJob.perform_later(@course.id)

        render json: {
          course_id: @course.id,
          generation_status: @course.generation_status,
          job_status: 'queued'
        }, status: :accepted
      end

      private

      def set_course
        @course = Course.find(params[:id])
      end

      def course_params
        params.require(:course).permit(:title, :description, :course_content, :outcome, :target_goal, :difficulty, :duration_days, :published)
      end

      def course_payload(course, include_creator: false, include_curriculum: false)
        payload = {
          id: course.id,
          title: course.title,
          description: course.description,
          outcome: course.outcome,
          target_goal: course.target_goal,
          difficulty: course.difficulty,
          duration_days: course.duration_days,
          published: course.published,
          generation_status: course.generation_status
        }

        if include_creator
          payload[:creator] = {
            id: course.creator.id,
            email: course.creator.email,
            role: course.creator.role
          }
        end

        if include_curriculum
          payload[:modules] = course.course_modules.order(:position).map do |course_module|
            {
              id: course_module.id,
              title: course_module.title,
              description: course_module.description,
              position: course_module.position,
              lessons: course_module.lessons.order(:position).map do |lesson|
                {
                  id: lesson.id,
                  title: lesson.title,
                  body: lesson.body,
                  position: lesson.position,
                  is_preview: lesson.is_preview,
                  due_offset_days: lesson.due_offset_days,
                  questions: lesson.questions.order(:position, :id).map do |question|
                    {
                      id: question.id,
                      body: question.body,
                      question_type: question.question_type,
                      topic: question.topic,
                      explanation: question.explanation,
                      position: question.position,
                      choices: question.choices.map do |choice|
                        {
                          id: choice.id,
                          body: choice.body
                        }
                      end
                    }
                  end
                }
              end
            }
          end
        end

        payload
      end
    end
  end
end