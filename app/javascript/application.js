import "@hotwired/turbo-rails"

const COURSE_EDITOR_POLL_INTERVAL_MS = 1500

let courseEditorPollTimeoutId = null
let courseEditorPollAbortController = null

function courseEditorElement() {
	return document.querySelector("[data-course-editor-poll-url]")
}

function courseEditorGenerating(element) {
	return element?.dataset.courseEditorGenerating === "true"
}

function stopCourseEditorPolling() {
	if (courseEditorPollTimeoutId) {
		clearTimeout(courseEditorPollTimeoutId)
		courseEditorPollTimeoutId = null
	}

	if (courseEditorPollAbortController) {
		courseEditorPollAbortController.abort()
		courseEditorPollAbortController = null
	}
}

async function pollCourseEditor() {
	const element = courseEditorElement()
	if (!courseEditorGenerating(element)) {
		stopCourseEditorPolling()
		return
	}

	courseEditorPollAbortController = new AbortController()

	try {
		const response = await fetch(element.dataset.courseEditorPollUrl, {
			credentials: "same-origin",
			headers: { Accept: "text/vnd.turbo-stream.html" },
			signal: courseEditorPollAbortController.signal
		})

		if (response.ok) {
			const message = await response.text()
			if (message.trim() !== "") {
				window.Turbo.renderStreamMessage(message)
			}
		}
	} catch (error) {
		if (error.name !== "AbortError") {
			console.error("Course editor polling failed", error)
		}
	} finally {
		courseEditorPollAbortController = null

		if (courseEditorGenerating(courseEditorElement())) {
			courseEditorPollTimeoutId = window.setTimeout(pollCourseEditor, COURSE_EDITOR_POLL_INTERVAL_MS)
		}
	}
}

function refreshCourseEditorPolling() {
	const element = courseEditorElement()

	if (!courseEditorGenerating(element)) {
		stopCourseEditorPolling()
		return
	}

	if (courseEditorPollAbortController || courseEditorPollTimeoutId) {
		return
	}

	courseEditorPollTimeoutId = window.setTimeout(pollCourseEditor, COURSE_EDITOR_POLL_INTERVAL_MS)
}

function handleCorrectChoiceChange(event) {
	if (!(event.target instanceof HTMLInputElement) || !event.target.matches("[data-choice-correct-checkbox]")) {
		return
	}

	if (!event.target.checked) {
		return
	}

	const choiceGroup = event.target.closest("[data-choice-group]")
	if (!choiceGroup) {
		return
	}

	choiceGroup.querySelectorAll("[data-choice-correct-checkbox]").forEach((checkbox) => {
		if (checkbox !== event.target && checkbox instanceof HTMLInputElement) {
			checkbox.checked = false
		}
	})
}

document.addEventListener("turbo:load", refreshCourseEditorPolling)
document.addEventListener("turbo:render", refreshCourseEditorPolling)
document.addEventListener("turbo:submit-end", () => window.setTimeout(refreshCourseEditorPolling, 0))
document.addEventListener("turbo:before-stream-render", () => window.setTimeout(refreshCourseEditorPolling, 0))
document.addEventListener("turbo:before-cache", stopCourseEditorPolling)
document.addEventListener("change", handleCorrectChoiceChange)