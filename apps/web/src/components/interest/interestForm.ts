import { CAMPUSES, type Campus, DOCUMENT_TYPES, type DocumentType, type RegistrationData } from '../../services/registrationApi';

/** Fields of the form, in the order they are shown. */
export const FORM_FIELDS = [
  'first_name',
  'last_name',
  'document_type',
  'document_number',
  'birth_date',
  'email',
  'phone',
  'campus_interest',
] as const satisfies readonly (keyof RegistrationData)[];

export type FormField = (typeof FORM_FIELDS)[number];
export type FormValues = Record<FormField, string>;

/** Reasons the contract defines to reject a field. */
export type ErrorCode = 'required' | 'invalid_format' | 'too_young' | 'unknown_option';
export type FormErrors = Partial<Record<FormField, ErrorCode>>;

export const EMPTY_VALUES: FormValues = {
  first_name: '',
  last_name: '',
  document_type: '',
  document_number: '',
  birth_date: '',
  email: '',
  phone: '',
  campus_interest: '',
};

export const PHONE_PREFIX = '+57';
const MIN_AGE = 18;

const FORMATS: Partial<Record<FormField, RegExp>> = {
  first_name: /^\p{L}[\p{L} '-]{0,79}$/u,
  last_name: /^\p{L}[\p{L} '-]{0,79}$/u,
  document_number: /^[a-z0-9]{4,20}$/i,
  email: /^(?=.{1,254}$)[^@\s]+@[^@\s]+\.[^@\s]+$/,
  phone: /^\d{10}$/,
  birth_date: /^\d{4}-\d{2}-\d{2}$/,
};

/** Returns the last birth date that meets the minimum age, as `YYYY-MM-DD`. */
export function latestBirthDate(today = new Date()): string {
  const month = String(today.getMonth() + 1).padStart(2, '0');
  const day = String(today.getDate()).padStart(2, '0');
  return `${today.getFullYear() - MIN_AGE}-${month}-${day}`;
}

/** Removes the separators people add when they type or paste a value. */
export function normalize(values: FormValues): FormValues {
  const clean = (value: string) => value.trim().replace(/\s+/g, ' ').replace(/[’‘]/g, "'");
  return {
    ...values,
    first_name: clean(values.first_name),
    last_name: clean(values.last_name),
    email: values.email.trim().toLowerCase(),
    document_number: values.document_number.replace(/[\s.-]/g, ''),
    phone: values.phone.replace(/[\s()-]/g, '').replace(/^\+?57(?=\d{10}$)/, ''),
  };
}

function checkField(field: FormField, value: string): ErrorCode | null {
  if (!value) return 'required';
  if (FORMATS[field]?.test(value) === false) return 'invalid_format';
  if (field === 'birth_date' && value > latestBirthDate()) return 'too_young';
  return null;
}

/** Checks the values for quick feedback. The backend checks them again and has the last word. */
export function validate(values: FormValues): FormErrors {
  const found = FORM_FIELDS.flatMap((field) => {
    const code = checkField(field, values[field]);
    return code ? [[field, code] as const] : [];
  });
  return Object.fromEntries(found);
}

/** Turns valid values into the body of the contract. */
export function toRegistration(values: FormValues): RegistrationData {
  return {
    ...values,
    phone: `${PHONE_PREFIX}${values.phone}`,
    document_type: DOCUMENT_TYPES.find((type) => type === values.document_type) as DocumentType,
    campus_interest: CAMPUSES.find((campus) => campus === values.campus_interest) as Campus,
  };
}
