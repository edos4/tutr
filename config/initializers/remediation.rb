Rails.application.config.remediation_threshold = ENV.fetch('REMEDIATION_THRESHOLD', 3).to_i

module RemediationConfig
	module_function

	def threshold
		ENV.fetch('REMEDIATION_THRESHOLD', Rails.application.config.remediation_threshold || 3).to_i
	end
end