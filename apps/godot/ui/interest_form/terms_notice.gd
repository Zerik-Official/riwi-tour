## The terms and conditions and the privacy notice the visitor accepts in the interest form.
##
## There is one versioned text for the web and for the experience, defined by the consent story (#15). Until that text
## exists, the one below is a provisional summary: replacing it, and its version, is the only change needed.
class_name TermsNotice
extends RefCounted

## Version sent as [code]terms_version[/code]. The backend rejects versions it does not know.
const VERSION: String = "2026-01"

const _TEXT: String = (
	"Texto provisional, pendiente de la definición de términos y privacidad.\n\n"
	+ "Al guardar este formulario autorizas a RIWI a tratar tus datos personales para contactarte sobre la formación "
	+ "de programadores. Enviar el formulario no garantiza la admisión.\n\n"
	+ "Puedes pedir el acceso, la corrección o la eliminación de tus datos a RIWI. Tus datos no se usan para la "
	+ "analítica de la experiencia."
)


## Returns the text of the terms shown by the form.
static func text() -> String:
	return _TEXT
