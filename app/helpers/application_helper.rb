module ApplicationHelper
	def theme_data_attribute(theme)
		theme.presence || 'light'
	end

	def authenticated_page?
		current_user.present?
	end

	def authenticated_shell_variant
		current_user&.admin_level? ? 'admin' : 'student'
	end

	def current_dashboard_path
		return '/admin/dashboard' if current_user&.admin_level?

		'/dashboard'
	end

	def authenticated_navigation_items
		return [] unless current_user.present?

		if current_user.admin_level?
			[
				{ label: 'Overview', path: '/admin/dashboard' },
				{ label: 'Courses', path: '/admin/courses' },
				{ label: 'Certificates', path: '/admin/certificates' },
				{ label: 'Vouchers', path: '/admin/vouchers' },
				{ label: current_user.super_admin? ? 'Principals' : 'Teachers', path: '/admin/users' },
				{ label: 'AI Models', path: '/admin/ai_model_settings' }
			]
		else
			[
				{ label: 'Dashboard', path: '/dashboard' },
				{ label: 'Courses', path: '/courses' },
				{ label: 'Certificates', path: '/certificates' },
				{ label: 'Tutor', path: '/tutor' }
			]
		end
	end

	def authenticated_nav_active?(path)
		request.path == path || request.path.start_with?("#{path}/")
	end
end
