module ApplicationHelper
	def theme_data_attribute(theme)
		theme.presence || 'light'
	end
end
