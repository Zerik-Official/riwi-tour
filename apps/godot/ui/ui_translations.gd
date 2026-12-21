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
		&"form.title": "Registro de interés",
		&"form.first_name": "Nombres",
		&"form.last_name": "Apellidos",
		&"form.email": "Correo electrónico",
		&"form.document_type": "Tipo de documento",
		&"form.document_number": "Número de documento (sin puntos ni espacios)",
		&"form.phone": "Celular",
		&"form.birth_date": "Fecha de nacimiento",
		&"form.campus": "Sede de interés",
		&"form.terms_accept": "Acepto los términos y condiciones",
		&"form.terms_read": "Leer",
		&"form.terms_title": "Términos y privacidad",
		&"form.back": "Volver",
		&"form.submit": "Guardar",
		&"form.retry": "Reintentar",
		&"form.cancel": "Cancelar",
		&"form.close": "Cerrar",
		&"form.select": "Selecciona",
		&"form.day": "Día",
		&"form.month": "Mes",
		&"form.year": "Año",
		&"form.sent": "¡Listo! Recibimos tu registro.\nEnviarlo no garantiza la admisión.",
		&"form.status.sending": "Enviando…",
		&"form.status.check_fields": "Revisa los campos marcados.",
		&"form.status.network": "No pudimos conectar. Tus datos siguen aquí, intenta de nuevo.",
		&"form.status.rate_limited": "Demasiados intentos. Intenta de nuevo en %d s.",
		&"form.status.unavailable": "El servicio no está disponible ahora. Tus datos siguen aquí.",
		&"form.status.rejected": "No pudimos guardar el registro. Revisa los datos e intenta de nuevo.",
		&"form.error.required": "Este campo es obligatorio.",
		&"form.error.invalid_format": "El formato no es válido.",
		&"form.error.too_young": "No cumples la edad mínima.",
		&"form.error.unknown_option": "Selecciona una opción válida.",
		&"form.error.generic": "Revisa este campo.",
		&"form.month.january": "Enero",
		&"form.month.february": "Febrero",
		&"form.month.march": "Marzo",
		&"form.month.april": "Abril",
		&"form.month.may": "Mayo",
		&"form.month.june": "Junio",
		&"form.month.july": "Julio",
		&"form.month.august": "Agosto",
		&"form.month.september": "Septiembre",
		&"form.month.october": "Octubre",
		&"form.month.november": "Noviembre",
		&"form.month.december": "Diciembre",
		&"form.document_type.cc": "Cédula de ciudadanía",
		&"form.document_type.ti": "Tarjeta de identidad",
		&"form.document_type.ce": "Cédula de extranjería",
		&"form.document_type.passport": "Pasaporte",
		&"form.document_type.ppt": "PPT",
		&"form.document_type.other": "Otro",
		&"form.campus.medellin": "Medellín",
		&"form.campus.barranquilla": "Barranquilla",
		&"form.campus.armenia": "Armenia",
		&"form.campus.san_andres": "San Andrés Islas",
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
		&"form.title": "Interest registration",
		&"form.first_name": "First name",
		&"form.last_name": "Last name",
		&"form.email": "Email",
		&"form.document_type": "Document type",
		&"form.document_number": "Document number (no dots or spaces)",
		&"form.phone": "Mobile phone",
		&"form.birth_date": "Birth date",
		&"form.campus": "Campus of interest",
		&"form.terms_accept": "I accept the terms and conditions",
		&"form.terms_read": "Read",
		&"form.terms_title": "Terms and privacy",
		&"form.back": "Back",
		&"form.submit": "Save",
		&"form.retry": "Retry",
		&"form.cancel": "Cancel",
		&"form.close": "Close",
		&"form.select": "Select",
		&"form.day": "Day",
		&"form.month": "Month",
		&"form.year": "Year",
		&"form.sent": "Done! We received your registration.\nSending it does not guarantee admission.",
		&"form.status.sending": "Sending…",
		&"form.status.check_fields": "Check the marked fields.",
		&"form.status.network": "We could not connect. Your data is still here, try again.",
		&"form.status.rate_limited": "Too many attempts. Try again in %d s.",
		&"form.status.unavailable": "The service is not available right now. Your data is still here.",
		&"form.status.rejected": "We could not save the registration. Check the data and try again.",
		&"form.error.required": "This field is required.",
		&"form.error.invalid_format": "The format is not valid.",
		&"form.error.too_young": "You do not meet the minimum age.",
		&"form.error.unknown_option": "Select a valid option.",
		&"form.error.generic": "Check this field.",
		&"form.month.january": "January",
		&"form.month.february": "February",
		&"form.month.march": "March",
		&"form.month.april": "April",
		&"form.month.may": "May",
		&"form.month.june": "June",
		&"form.month.july": "July",
		&"form.month.august": "August",
		&"form.month.september": "September",
		&"form.month.october": "October",
		&"form.month.november": "November",
		&"form.month.december": "December",
		&"form.document_type.cc": "Citizen ID",
		&"form.document_type.ti": "Youth ID",
		&"form.document_type.ce": "Foreigner ID",
		&"form.document_type.passport": "Passport",
		&"form.document_type.ppt": "PPT",
		&"form.document_type.other": "Other",
		&"form.campus.medellin": "Medellín",
		&"form.campus.barranquilla": "Barranquilla",
		&"form.campus.armenia": "Armenia",
		&"form.campus.san_andres": "San Andrés Islands",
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
