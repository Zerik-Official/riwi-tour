import type { Locale } from '../../types/analytics';
import type { Campus, DocumentType } from '../../services/registrationApi';
import type { ErrorCode, FormField } from './interestForm';

interface InterestCopy {
  title: string;
  intro: string;
  close: string;
  fields: Record<FormField, string>;
  hints: Partial<Record<FormField, string>>;
  choose: string;
  documents: Record<DocumentType, string>;
  campuses: Record<Campus, string>;
  errors: Record<ErrorCode, Partial<Record<FormField, string>> & { other: string }>;
  consent: string;
  consentRequired: string;
  outdatedNotice: string;
  notApplication: string;
  submit: string;
  submitting: string;
  retry: string;
  retryIn: (seconds: number) => string;
  failures: { network: string; rateLimited: string; unavailable: string; fields: string };
  successTitle: string;
  successText: string;
  successClose: string;
}

/** Texts of the form. `consent` and `notApplication` were approved by RIWI in docs/generals/consent-requirements.md. */
export const INTEREST_COPY: Record<Locale, InterestCopy> = {
  es: {
    title: 'Quiero ser Coder',
    intro: 'Déjanos tus datos y RIWI te contactará para hablarte de la formación.',
    close: 'Cerrar el formulario',
    fields: {
      first_name: 'Nombres',
      last_name: 'Apellidos',
      document_type: 'Tipo de documento',
      document_number: 'Número de documento',
      birth_date: 'Fecha de nacimiento',
      email: 'Correo',
      phone: 'Celular',
      campus_interest: 'Sede de interés',
    },
    hints: { birth_date: 'Debes tener 18 años o más.' },
    choose: 'Elige una opción',
    documents: {
      cc: 'Cédula de ciudadanía',
      ti: 'Tarjeta de identidad',
      ce: 'Cédula de extranjería',
      passport: 'Pasaporte',
      ppt: 'Permiso por Protección Temporal (PPT)',
      other: 'Otro',
    },
    campuses: { medellin: 'Medellín', barranquilla: 'Barranquilla', armenia: 'Armenia', san_andres: 'San Andrés' },
    errors: {
      required: {
        document_type: 'Elige tu tipo de documento.',
        birth_date: 'Elige tu fecha de nacimiento.',
        campus_interest: 'Elige una sede.',
        other: 'Completa este dato.',
      },
      invalid_format: {
        first_name: 'Usa solo letras, espacios, guiones o apóstrofos.',
        last_name: 'Usa solo letras, espacios, guiones o apóstrofos.',
        document_number: 'Escribe entre 4 y 20 letras o números.',
        birth_date: 'Elige una fecha válida.',
        email: 'Escribe un correo válido, como nombre@correo.com.',
        phone: 'Escribe los 10 dígitos de tu celular.',
        other: 'Revisa este dato.',
      },
      too_young: { other: 'Este formulario es para personas de 18 años o más.' },
      unknown_option: { other: 'Esta opción ya no está disponible. Elige otra.' },
    },
    consent: 'He leído el aviso de privacidad y autorizo el tratamiento de mis datos personales para que RIWI me contacte sobre mi interés en la formación.',
    consentRequired: 'Debes autorizar el tratamiento de tus datos para enviar el formulario.',
    outdatedNotice: 'El aviso de privacidad cambió mientras llenabas el formulario. Recarga la página para leer la versión nueva antes de enviarlo.',
    notApplication: 'Este formulario registra tu interés. No es la inscripción oficial y no garantiza la admisión ni un cupo.',
    submit: 'Enviar mis datos',
    submitting: 'Enviando…',
    retry: 'Intentar de nuevo',
    retryIn: (seconds) => `Intentar de nuevo en ${seconds} s`,
    failures: {
      network: 'No hay conexión con el servidor. Tus datos siguen aquí: revisa tu internet e inténtalo de nuevo.',
      rateLimited: 'Hay demasiados envíos en este momento. Tus datos siguen aquí: espera un poco e inténtalo de nuevo.',
      unavailable: 'No pudimos recibir tus datos. Siguen aquí: inténtalo de nuevo en unos minutos.',
      fields: 'Revisa los datos marcados.',
    },
    successTitle: 'Recibimos tus datos',
    successText: 'RIWI te contactará por WhatsApp o correo para contarte sobre la formación. Recuerda que esta no es la inscripción oficial.',
    successClose: 'Volver a la página',
  },
  en: {
    title: 'I want to be a Coder',
    intro: 'Leave us your details and RIWI will contact you about the training.',
    close: 'Close the form',
    fields: {
      first_name: 'First name',
      last_name: 'Last name',
      document_type: 'Document type',
      document_number: 'Document number',
      birth_date: 'Birth date',
      email: 'Email',
      phone: 'Mobile phone',
      campus_interest: 'Campus of interest',
    },
    hints: { birth_date: 'You must be 18 or older.' },
    choose: 'Choose an option',
    documents: {
      cc: 'Colombian citizen ID (CC)',
      ti: 'Colombian identity card (TI)',
      ce: 'Foreigner ID (CE)',
      passport: 'Passport',
      ppt: 'Temporary Protection Permit (PPT)',
      other: 'Other',
    },
    campuses: { medellin: 'Medellín', barranquilla: 'Barranquilla', armenia: 'Armenia', san_andres: 'San Andrés' },
    errors: {
      required: {
        document_type: 'Choose your document type.',
        birth_date: 'Choose your birth date.',
        campus_interest: 'Choose a campus.',
        other: 'Fill in this field.',
      },
      invalid_format: {
        first_name: 'Use only letters, spaces, hyphens or apostrophes.',
        last_name: 'Use only letters, spaces, hyphens or apostrophes.',
        document_number: 'Enter 4 to 20 letters or numbers.',
        birth_date: 'Choose a valid date.',
        email: 'Enter a valid email, like name@mail.com.',
        phone: 'Enter the 10 digits of your mobile phone.',
        other: 'Check this field.',
      },
      too_young: { other: 'This form is for people aged 18 or older.' },
      unknown_option: { other: 'This option is no longer available. Choose another one.' },
    },
    consent: 'I have read the privacy notice and I authorize the processing of my personal data so that RIWI can contact me about my interest in the training.',
    consentRequired: 'You must authorize the processing of your data to send the form.',
    outdatedNotice: 'The privacy notice changed while you were filling in the form. Reload the page to read the new version before sending it.',
    notApplication: 'This form registers your interest. It is not the official application and does not guarantee admission or a place.',
    submit: 'Send my details',
    submitting: 'Sending…',
    retry: 'Try again',
    retryIn: (seconds) => `Try again in ${seconds} s`,
    failures: {
      network: 'There is no connection with the server. Your details are still here: check your internet and try again.',
      rateLimited: 'There are too many submissions right now. Your details are still here: wait a moment and try again.',
      unavailable: 'We could not receive your details. They are still here: try again in a few minutes.',
      fields: 'Check the marked fields.',
    },
    successTitle: 'We received your details',
    successText: 'RIWI will contact you by WhatsApp or email to tell you about the training. Remember that this is not the official application.',
    successClose: 'Back to the page',
  },
};
