## Texts shown to the visitor in each supported language. Spanish is the default; the page can switch to English.
class_name UiTranslations
extends RefCounted

const _MESSAGES: Dictionary[String, Dictionary] = {
	"es": {
		&"resume.title": "Bienvenido de nuevo",
		&"resume.message": "Tienes un recorrido guardado. ¿Quieres continuar donde lo dejaste?",
		&"resume.outdated": "Tu recorrido guardado es de una versión anterior de la experiencia y ya no se puede continuar.",
		&"resume.continue": "Continuar",
		&"resume.restart": "Empezar de nuevo",
		&"computer.use_key": "E · Usar el computador",
		&"computer.use": "Usar el computador",
		&"computer.title": "Computador",
		&"computer.registration": "Registro",
		&"computer.exit": "Salir",
	},
	"en": {
		&"resume.title": "Welcome back",
		&"resume.message": "You have a saved tour. Do you want to continue where you left off?",
		&"resume.outdated": "Your saved tour is from an older version of the experience and can no longer be continued.",
		&"resume.continue": "Continue",
		&"resume.restart": "Start over",
		&"computer.use_key": "E · Use the computer",
		&"computer.use": "Use the computer",
		&"computer.title": "Computer",
		&"computer.registration": "Registration",
		&"computer.exit": "Leave",
	},
}

static var _registered: bool = false


## Registers the translations once and makes Spanish the active language.
static func ensure_registered() -> void:
	if _registered:
		return
	_registered = true
	for locale: String in _MESSAGES:
		var translation: Translation = Translation.new()
		translation.locale = locale
		var messages: Dictionary = _MESSAGES[locale]
		for key: StringName in messages:
			translation.add_message(key, messages[key])
		TranslationServer.add_translation(translation)
	TranslationServer.set_locale(ClientInfo.DEFAULT_LOCALE)


## Switches the visible texts to [param locale] when it is supported.
static func set_locale(locale: String) -> void:
	ensure_registered()
	if locale in PageMessage.SUPPORTED_LOCALES:
		TranslationServer.set_locale(locale)
