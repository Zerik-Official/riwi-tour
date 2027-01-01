import type { Locale } from '../../types/analytics';

interface PrivacyNotice {
  title: string;
  version: string;
  sections: readonly { title: string; text: string }[];
  /** Closing paragraph, split around the link to the policy of RIWI. */
  policy: { before: string; link: string; after: string };
}

/**
 * Privacy notice of the interest form, as RIWI approved it in docs/generals/consent-requirements.md. Change it only
 * together with `VITE_TERMS_VERSION`: every registration records the version its author read.
 */
export const PRIVACY_NOTICE: Record<Locale, PrivacyNotice> = {
  es: {
    title: 'Aviso de privacidad del formulario de interés',
    version: 'Versión',
    sections: [
      {
        title: 'Quién es responsable de tus datos',
        text: 'RIWI S.A.S., NIT 901655483-3. Calle 16 # 55-129, Centro Comercial de Moda Outlet, Medellín, Antioquia. Correo: administracion@riwi.io. Teléfono: 301 702 2260.',
      },
      {
        title: 'Qué datos recogemos',
        text: 'Nombre, apellido, correo, tipo y número de documento, teléfono, fecha de nacimiento y sede de interés. También guardamos la versión de este aviso, la fecha y el lugar desde donde lo aceptaste.',
      },
      {
        title: 'Para qué los usamos',
        text: 'Para registrar tu interés, contactarte por WhatsApp o correo sobre la formación de RIWI, comprobar la edad mínima, evitar registros duplicados y atender solicitudes sobre tus datos.',
      },
      {
        title: 'Tu recorrido por la experiencia',
        text: 'Si aceptaste la analítica, relacionamos tu recorrido con este registro. Si no la aceptaste, no lo hacemos. Puedes registrarte igual.',
      },
      {
        title: 'Quién puede verlos',
        text: 'Solo el personal autorizado de RIWI. Tu registro se guarda en un servidor propio. Para contactarte usamos un servicio de correo (Resend) y WhatsApp, que reciben solo los datos necesarios y pueden estar fuera de Colombia. No vendemos tus datos.',
      },
      {
        title: 'Cuánto tiempo los guardamos',
        text: '12 meses desde el envío. Después los eliminamos, salvo que una ley exija conservarlos.',
      },
      {
        title: 'Tus derechos',
        text: 'Puedes conocer, actualizar y corregir tus datos, pedir prueba de esta autorización, saber cómo los usamos, retirar tu autorización y pedir que los eliminemos. También puedes presentar una queja ante la Superintendencia de Industria y Comercio.',
      },
      {
        title: 'Cómo ejercerlos',
        text: 'Escribe a administracion@riwi.io e indica tu nombre, tu documento, el correo con el que te registraste y qué necesitas. La política explica qué documentos debes adjuntar. Respondemos las consultas en máximo 10 días hábiles y los reclamos en máximo 15. Si necesitamos más tiempo, te avisaremos.',
      },
      {
        title: 'Edad',
        text: 'Este formulario es para personas de 18 años o más.',
      },
      {
        title: 'Esto no es una inscripción',
        text: 'Enviar el formulario no garantiza la admisión, una beca ni un cupo.',
      },
    ],
    policy: { before: 'Consulta la ', link: 'Política de Tratamiento de Datos Personales', after: '. Si este aviso cambia, publicaremos una versión nueva.' },
  },
  en: {
    title: 'Privacy notice of the interest form',
    version: 'Version',
    sections: [
      {
        title: 'Who is responsible for your data',
        text: 'RIWI S.A.S., tax ID (NIT) 901655483-3. Calle 16 # 55-129, Centro Comercial de Moda Outlet, Medellín, Antioquia, Colombia. Email: administracion@riwi.io. Phone: +57 301 702 2260.',
      },
      {
        title: 'What we collect',
        text: 'First name, last name, email, document type and number, phone, birth date and campus of interest. We also store the version of this notice, the date and the place where you accepted it.',
      },
      {
        title: 'What we use it for',
        text: 'To register your interest, contact you by WhatsApp or email about RIWI training, check the minimum age, avoid duplicate registrations and answer requests about your data.',
      },
      {
        title: 'Your visit to the experience',
        text: 'If you accepted analytics, we link your visit to this registration. If you did not, we do not. You can register either way.',
      },
      {
        title: 'Who can see it',
        text: 'Only authorized RIWI staff. Your registration is stored on our own server. To contact you we use an email service (Resend) and WhatsApp, which receive only the data they need and may be outside Colombia. We do not sell your data.',
      },
      {
        title: 'How long we keep it',
        text: '12 months from submission. Then we delete it, unless a law requires us to keep it.',
      },
      {
        title: 'Your rights',
        text: 'You can access, update and correct your data, ask for proof of this authorization, know how we use it, withdraw your authorization and ask us to delete it. You can also file a complaint with the Superintendencia de Industria y Comercio, the Colombian data protection authority.',
      },
      {
        title: 'How to use them',
        text: 'Write to administracion@riwi.io with your name, your document, the email you registered with and what you need. The policy explains which documents to attach. We answer inquiries within 10 business days and claims within 15. If we need more time, we will tell you.',
      },
      {
        title: 'Age',
        text: 'This form is for people aged 18 or older.',
      },
      {
        title: 'This is not an application',
        text: 'Submitting the form does not guarantee admission, a scholarship or a place.',
      },
    ],
    policy: { before: 'Read the ', link: 'Personal Data Processing Policy', after: ' (in Spanish). If this notice changes, we will publish a new version.' },
  },
};
