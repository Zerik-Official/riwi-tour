import type { Locale, RoomId } from '../types/analytics';

export const OFFICIAL = {
  tagline: 'Impulsamos talento Tech nativo en IA de Colombia para el mundo',
  approaText: 'Sede Barranquilla — Calle 40 #46-223',
  addressFooter: 'Calle 40 #46-223, Barranquilla, Colombia',
  riwiUrl: 'https://riwi.io/',
  dataPolicyUrl: 'https://riwi.io/terminos/',
} as const;

export interface RoomContent {
  id: RoomId;
  step: string;
  iconKey: 'building' | 'code' | 'languages' | 'users' | 'folder' | 'briefcase';
  duration: string;
  title: Record<Locale, string>;
  description: Record<Locale, string>;
  /** Frase corta del diseño Figma (guía del visor) */
  detail: Record<Locale, string>;
  highlight: Record<Locale, string>;
}

export const ROOMS: RoomContent[] = [
  {
    id: 'fachada',
    step: '01',
    iconKey: 'building',
    duration: '≈ 40 s',
    title: { es: 'Fachada y Recepción', en: 'Facade & Reception' },
    description: {
      es: 'Llegada, bienvenida e historia de RIWI.',
      en: 'Arrival, welcome and the RIWI story.',
    },
    detail: { es: 'Tu llegada a RIWI Barranquilla', en: 'Your arrival at RIWI Barranquilla' },
    highlight: { es: 'Te recibe el Zorro Astronauta', en: 'Meet the Astronaut Fox' },
  },
  {
    id: 'aula-desarrollo',
    step: '02',
    iconKey: 'code',
    duration: '≈ 65 s',
    title: { es: 'Aula de Desarrollo', en: 'Development Classroom' },
    description: {
      es: 'Coders programando retos reales con IA.',
      en: 'Coders solving real-world challenges with AI.',
    },
    detail: { es: 'Donde las ideas se vuelven código', en: 'Where ideas become code' },
    highlight: { es: 'Práctica desde el día uno', en: 'Hands-on from day one' },
  },
  {
    id: 'aula-ingles',
    step: '03',
    iconKey: 'languages',
    duration: '≈ 50 s',
    title: { es: 'Aula de Inglés', en: 'English Classroom' },
    description: {
      es: 'Dinámicas de conversación y bilingüismo.',
      en: 'Conversation dynamics and bilingualism.',
    },
    detail: { es: 'Conecta con oportunidades globales', en: 'Connect with global opportunities' },
    highlight: { es: 'Inglés todos los días', en: 'English every day' },
  },
  {
    id: 'socioemocional',
    step: '04',
    iconKey: 'users',
    duration: '≈ 50 s',
    title: { es: 'Espacio Socioemocional', en: 'Socio-emotional Space' },
    description: {
      es: 'Trabajo en equipo y habilidades blandas.',
      en: 'Teamwork and soft skills.',
    },
    detail: { es: 'Aprender a crecer en equipo', en: 'Learning to grow as a team' },
    highlight: { es: 'Formación para la vida', en: 'Life skills formation' },
  },
  {
    id: 'zona-proyectos',
    step: '05',
    iconKey: 'folder',
    duration: '≈ 55 s',
    title: { es: 'Zona de Proyectos', en: 'Projects Zone' },
    description: {
      es: 'Soluciones reales creadas por coders.',
      en: 'Real solutions built by coders.',
    },
    detail: { es: 'Soluciones para el mundo real', en: 'Solutions for the real world' },
    highlight: { es: 'Portafolio desde la sede', en: 'Portfolio built on campus' },
  },
  {
    id: 'cierre',
    step: '06',
    iconKey: 'briefcase',
    duration: '≈ 40 s',
    title: { es: 'Cierre y Empleabilidad', en: 'Closing & Employability' },
    description: {
      es: 'Conexión con empresas aliadas y próximos pasos.',
      en: 'Connection with ally companies and next steps.',
    },
    detail: { es: 'El siguiente paso comienza aquí', en: 'The next step starts here' },
    highlight: { es: 'Tu ruta al empleo Tech', en: 'Your path to a Tech job' },
  },
];

export interface PillarContent {
  iconKey: 'code' | 'globe' | 'users';
  /** destino en el recorrido 3D (índice de sala) */
  roomIndex: number;
  title: Record<Locale, string>;
  description: Record<Locale, string>;
}

export const PILLARS: PillarContent[] = [
  {
    iconKey: 'code',
    roomIndex: 1,
    title: { es: 'Desarrollo de Software + IA', en: 'Software Development + AI' },
    description: {
      es: 'Entrenamiento 100% práctico y presencial creando con Inteligencia Artificial desde el día uno.',
      en: '100% practical, in-person training building with Artificial Intelligence from day one.',
    },
  },
  {
    iconKey: 'globe',
    roomIndex: 2,
    title: { es: 'Inglés', en: 'English' },
    description: {
      es: 'Bilingüismo integrado en la rutina diaria para conectar con el mercado global.',
      en: 'Bilingualism woven into your daily routine to connect with the global market.',
    },
  },
  {
    iconKey: 'users',
    roomIndex: 3,
    title: { es: 'Habilidades para la Vida', en: 'Life Skills' },
    description: {
      es: 'Formación socioemocional, trabajo en equipo y movilidad cognitiva.',
      en: 'Socio-emotional training, teamwork and cognitive mobility.',
    },
  },
];

export interface UiStrings {
  navWhat: string;
  navTour: string;
  navTraining: string;
  navPartners: string;
  navAdmin: string;
  navStart: string;
  heroTitleA: string;
  heroTitleB: string;
  heroTitleEm: string;
  heroEyebrow: string;
  heroTitle: string;
  heroTitleAccent: string;
  heroExplore: string;
  heroPara: string;
  ctaStart: string;
  ctaExplore: string;
  microProofBold: string;
  microProofText: string;
  stickerCode: string;
  stickerPlace: string;
  welcomeTitle: string;
  welcomeText: string;
  scrollCue: string;
  introKicker: string;
  introTitle: string;
  introText: string;
  stat1Label: string;
  stat2Label: string;
  stat3Label: string;
  pillarsLink: string;
  tourBadge: string;
  tourBadgeBold: string;
  tourTitleA: string;
  tourTitleEm: string;
  tourDurationLabel: string;
  tourStopsLabel: string;
  tourStep1: string;
  tourStep2: string;
  tourStep3: string;
  openTour3d: string;
  previewLive: string;
  previewFullscreen: string;
  previewStartTitle: string;
  previewStartText: string;
  guideStop: string;
  guideOf: string;
  guideNext: string;
  wasdHint: string;
  tourNote: string;
  spacesKicker: string;
  spacesTitle: string;
  spacesSubtitle: string;
  spacesCta: string;
  partnersLabel: string;
  ctaKicker: string;
  ctaFutureA: string;
  ctaFutureEm: string;
  ctaSectionText: string;
  ctaProcess: string;
  ctaCoder: string;
  ctaCoderText: string;
  ctaBusiness: string;
  ctaBusinessText: string;
  footerText: string;
  footerTagline: string;
  footerHours: string;
  footerPrivacy: string;
  footerData: string;
  footerConsent: string;
  consentTitle: string;
  consentIntro: string;
  consentBullets: string[];
  consentManageTitle: string;
  consentStatusGranted: string;
  consentStatusDenied: string;
  consentAcceptEnter: string;
  consentAccept: string;
  consentReject: string;
  consentPolicyLink: string;
  consentCancel: string;
  consentLegal: string;
  hudLive: string;
  hudFinish: string;
  hudExit: string;
  hudCollapse: string;
  hudExpand: string;
  hudReturn: string;
  resumeTitle: string;
  resumeText: string;
  resumeAccept: string;
  hudGuide: string;
  hudGuideTouch: string;
  hudRotate: string;
  hudRotateContinue: string;
  hudDismiss: string;
  hudQuality: string;
  hudDebug: string;
  qualityTitle: string;
  qualityHigh: string;
  qualityHighHint: string;
  qualityMedium: string;
  qualityMediumHint: string;
  qualityLow: string;
  qualityLowHint: string;
  qualityAdvice: string;
  qualityReloadNote: string;
  turnstileUnavailable: string;
  turnstileBlocked: string;
  turnstileFailed: string;
  turnstileUnsupported: string;
  turnstileRetry: string;
  conversionTitle: string;
  conversionSubtitle: string;
  conversionContinue: string;
}

export const UI: Record<Locale, UiStrings> = {
  es: {
    navWhat: 'Qué es RIWI',
    navTour: 'Recorrido 3D',
    navTraining: 'Formación',
    navPartners: 'Aliados',
    navAdmin: 'Panel Admin',
    navStart: 'Iniciar recorrido',
    heroTitleA: 'Conoce RIWI',
    heroTitleB: 'Barranquilla',
    heroTitleEm: 'desde adentro.',
    heroEyebrow: 'EXPERIENCIA INMERSIVA 3D',
    heroTitle: 'Sede',
    heroTitleAccent: 'Barranquilla',
    heroExplore: 'Explorar espacios',
    heroPara:
      'Una experiencia creada por coders para mostrarte dónde el talento, la tecnología y las oportunidades se encuentran. Impulsamos talento Tech nativo en IA de Colombia para el mundo.',
    ctaStart: 'Iniciar Recorrido 3D',
    ctaExplore: 'Conocer los programas',
    microProofBold: '+2.000 coders',
    microProofText: 'ya viven la experiencia RIWI',
    stickerCode: 'APRENDE CÓDIGO',
    stickerPlace: 'SEDE BAQ',
    welcomeTitle: '¡Hola, soy Riwito!',
    welcomeText: 'Te acompañaré en este viaje.',
    scrollCue: 'SCROLL PARA DESCUBRIR',
    introKicker: 'LO QUE NOS MUEVE',
    introTitle: 'Mucho más que código.',
    introText:
      'Formamos talento integral listo para resolver retos reales y construir nuevas posibilidades.',
    stat1Label: 'Aprendizaje práctico',
    stat2Label: 'Pilares de formación',
    stat3Label: 'Posibilidades de crecer',
    pillarsLink: 'Descubrir este espacio',
    tourBadge: 'Recorrido guiado',
    tourBadgeBold: '4 a 6 min',
    tourTitleA: 'Entra. Explora.',
    tourTitleEm: 'Imagina tu futuro.',
    tourDurationLabel: 'Duración estimada',
    tourStopsLabel: 'Experiencia completa',
    tourStep1: 'Entra sin instalar',
    tourStep2: 'Explora 6 espacios',
    tourStep3: 'Imagina tu futuro',
    openTour3d: 'Abrir Recorrido 3D',
    previewLive: 'RECORRIDO ACTIVO',
    previewFullscreen: 'Pantalla completa',
    previewStartTitle: 'Comenzar la experiencia',
    previewStartText: 'Usa el mouse para mirar alrededor · 4 a 6 min · 6 paradas',
    guideStop: 'PARADA',
    guideOf: 'DE',
    guideNext: 'Siguiente parada',
    wasdHint: 'PARA MOVERTE',
    tourNote: 'Haz clic en una parada para navegar directamente',
    spacesKicker: 'SEDE BARRANQUILLA',
    spacesTitle: 'Las 6 salas que conocerás por dentro',
    spacesSubtitle:
      'Vive un recorrido interactivo en primera persona por nuestra sede en Barranquilla guiado por el Zorro Astronauta de RIWI, sin instalar aplicaciones. Toca un espacio para iniciar.',
    spacesCta: 'Visitar en 3D',
    partnersLabel: 'Aliados estratégicos',
    ctaKicker: 'TU PRÓXIMO CAPÍTULO',
    ctaFutureA: 'El futuro no se espera.',
    ctaFutureEm: 'Se programa.',
    ctaSectionText:
      'Da el primer paso hacia una carrera en tecnología. En RIWI te damos las herramientas; tú pones las ganas.',
    ctaProcess: 'Conocer el proceso',
    ctaCoder: 'Quiero ser Coder',
    ctaCoderText: 'Becas 100% condonables y formación intensiva presencial. Conoce cómo postularte.',
    ctaBusiness: 'Busco talento Tech',
    ctaBusinessText: 'Talento confiable a la medida para tu equipo y espacios de coworking en la sede.',
    footerText:
      'Experiencia Inmersiva 3D — Sede RIWI Barranquilla.',
    footerTagline: 'Donde el talento se convierte en oportunidades.',
    footerHours: 'Lun—Vie · 7:00 a.m. — 7:00 p.m.',
    footerPrivacy: 'Política de privacidad',
    footerData: 'Tratamiento de datos',
    footerConsent: 'Permiso de analítica',
    consentTitle: 'Antes de entrar a la sede 3D',
    consentIntro:
      'Medimos cómo se usa la experiencia para mejorarla. Para entrar necesitamos tu permiso. Si aceptas, guardamos:',
    consentBullets: [
      'Un identificador aleatorio en tu navegador, sin tu nombre ni tus datos de contacto.',
      'El tiempo en cada sala y si terminas el recorrido.',
      'De dónde llegas (red social o código QR) y tu ciudad aproximada. No guardamos tu dirección IP.',
    ],
    consentManageTitle: 'Permiso de analítica',
    consentStatusGranted: 'Tu elección actual: analítica aceptada.',
    consentStatusDenied: 'Tu elección actual: analítica rechazada.',
    consentAcceptEnter: 'Aceptar y entrar',
    consentAccept: 'Aceptar analítica',
    consentReject: 'Rechazar analítica',
    consentPolicyLink: 'Política de Tratamiento de Datos',
    consentCancel: 'Cancelar',
    consentLegal: 'Si no aceptas, puedes seguir viendo la página, pero no entrar al recorrido 3D. Este permiso no cubre el formulario de interés, que pide su propia autorización. Si aceptas y luego te registras, relacionaremos tu recorrido con tu registro. Puedes retirar tu permiso en el pie de página.',
    hudLive: 'En vivo · Sede Barranquilla',
    hudFinish: 'Finalizar Recorrido',
    hudExit: 'Salir',
    hudCollapse: 'Ver sitio',
    hudExpand: 'Pantalla completa',
    hudReturn: 'Volver a la experiencia',
    resumeTitle: '¿Quieres reanudar la experiencia?',
    resumeText: 'La página se recargó mientras estabas en el recorrido 3D.',
    resumeAccept: 'Reanudar',
    hudGuide: 'Te acompañaré en este viaje. Usa WASD o arrastra para mirar.',
    hudGuideTouch: 'Usa el joystick para moverte y arrastra para mirar.',
    hudRotate: 'Gira tu teléfono para recorrer la sede en horizontal',
    hudRotateContinue: 'Continuar en vertical',
    hudDismiss: 'Cerrar mensaje',
    hudQuality: 'Calidad gráfica',
    hudDebug: 'Depuración',
    qualityTitle: 'Calidad gráfica',
    qualityHigh: 'Alta',
    qualityHighHint: 'Nubes y ciclo de día',
    qualityMedium: 'Media',
    qualityMediumHint: 'Cielo liviano y sombras',
    qualityLow: 'Baja',
    qualityLowHint: 'La más liviana',
    qualityAdvice: 'Si la experiencia se cierra, se ve en negro o va lenta, baja la calidad.',
    qualityReloadNote: 'Al cambiarla la experiencia se recarga y puedes continuar donde ibas.',
    turnstileUnavailable: 'La verificación de seguridad no está disponible en este momento.',
    turnstileBlocked: 'No se pudo cargar la verificación de seguridad. Revisa tu conexión o desactiva el bloqueador de contenido en esta página.',
    turnstileFailed: 'No se pudo completar la verificación de seguridad. Inténtalo de nuevo.',
    turnstileUnsupported: 'Tu navegador no es compatible con la verificación de seguridad. Actualízalo o usa otro.',
    turnstileRetry: 'Reintentar',
    conversionTitle: '¡Gracias por recorrer RIWI Barranquilla con nuestro Zorro Astronauta!',
    conversionSubtitle: 'Completaste el recorrido por la sede. Elige cómo quieres continuar tu historia con RIWI.',
    conversionContinue: 'Seguir explorando la sede',
  },
  en: {
    navWhat: 'What is RIWI',
    navTour: '3D Tour',
    navTraining: 'Training',
    navPartners: 'Partners',
    navAdmin: 'Admin Panel',
    navStart: 'Start the tour',
    heroTitleA: 'Meet RIWI',
    heroTitleB: 'Barranquilla',
    heroTitleEm: 'from inside.',
    heroEyebrow: 'IMMERSIVE 3D EXPERIENCE',
    heroTitle: '',
    heroTitleAccent: 'Barranquilla Campus',
    heroExplore: 'Explore spaces',
    heroPara:
      'An experience created by coders to show you where talent, technology and opportunity meet. We empower native Tech talent in AI from Colombia to the world.',
    ctaStart: 'Start the 3D Tour',
    ctaExplore: 'See the programs',
    microProofBold: '+2,000 coders',
    microProofText: 'already live the RIWI experience',
    stickerCode: 'LEARN TO CODE',
    stickerPlace: 'BAQ CAMPUS',
    welcomeTitle: "Hi, I'm Riwito!",
    welcomeText: "I'll walk with you on this journey.",
    scrollCue: 'SCROLL TO DISCOVER',
    introKicker: 'WHAT DRIVES US',
    introTitle: 'Much more than code.',
    introText:
      'We train well-rounded talent ready to solve real challenges and build new possibilities.',
    stat1Label: 'Practical learning',
    stat2Label: 'Training pillars',
    stat3Label: 'Ways to grow',
    pillarsLink: 'Discover this space',
    tourBadge: 'Guided tour',
    tourBadgeBold: '4 to 6 min',
    tourTitleA: 'Step in. Explore.',
    tourTitleEm: 'Imagine your future.',
    tourDurationLabel: 'Estimated duration',
    tourStopsLabel: 'Full experience',
    tourStep1: 'Step in with no install',
    tourStep2: 'Explore 6 spaces',
    tourStep3: 'Imagine your future',
    openTour3d: 'Open 3D Tour',
    previewLive: 'TOUR LIVE',
    previewFullscreen: 'Full screen',
    previewStartTitle: 'Start the experience',
    previewStartText: 'Use your mouse to look around · 4 to 6 min · 6 stops',
    guideStop: 'STOP',
    guideOf: 'OF',
    guideNext: 'Next stop',
    wasdHint: 'TO MOVE',
    tourNote: 'Click a stop to jump straight there',
    spacesKicker: 'BARRANQUILLA CAMPUS',
    spacesTitle: 'The 6 rooms you will explore inside',
    spacesSubtitle:
      'Enjoy an interactive first-person tour of our Barranquilla campus guided by the RIWI Astronaut Fox — no apps to install. Tap a space to start.',
    spacesCta: 'Visit in 3D',
    partnersLabel: 'Strategic partners',
    ctaKicker: 'YOUR NEXT CHAPTER',
    ctaFutureA: "The future won't wait.",
    ctaFutureEm: 'You program it.',
    ctaSectionText:
      'Take the first step toward a Tech career. At RIWI we give you the tools; you bring the drive.',
    ctaProcess: 'Learn about the process',
    ctaCoder: 'I want to be a Coder',
    ctaCoderText: '100% forgivable scholarships and intensive in-person training. Learn how to apply.',
    ctaBusiness: "I'm looking for Tech talent",
    ctaBusinessText: 'Reliable, tailored Tech talent for your team plus coworking spaces on campus.',
    footerText:
      'Immersive 3D Experience — RIWI Barranquilla Campus.',
    footerTagline: 'Where talent becomes opportunity.',
    footerHours: 'Mon—Fri · 7:00 a.m. — 7:00 p.m.',
    footerPrivacy: 'Privacy policy',
    footerData: 'Data processing',
    footerConsent: 'Analytics permission',
    consentTitle: 'Before entering the 3D campus',
    consentIntro:
      'We measure how the experience is used so we can improve it. We need your permission to let you in. If you accept, we store:',
    consentBullets: [
      'A random identifier in your browser, without your name or contact details.',
      'The time in each room and whether you finish the tour.',
      'Where you come from (social network or QR code) and your approximate city. We do not store your IP address.',
    ],
    consentManageTitle: 'Analytics permission',
    consentStatusGranted: 'Your current choice: analytics accepted.',
    consentStatusDenied: 'Your current choice: analytics rejected.',
    consentAcceptEnter: 'Accept and enter',
    consentAccept: 'Accept analytics',
    consentReject: 'Reject analytics',
    consentPolicyLink: 'Data Processing Policy',
    consentCancel: 'Cancel',
    consentLegal: 'If you do not accept, you can keep browsing the page, but not enter the 3D tour. This permission does not cover the interest form, which asks for its own authorization. If you accept and register later, we will link your visit to your registration. You can withdraw your permission in the footer.',
    hudLive: 'Live · Barranquilla Campus',
    hudFinish: 'Finish Tour',
    hudExit: 'Exit',
    hudCollapse: 'See the website',
    hudExpand: 'Full screen',
    hudReturn: 'Back to the experience',
    resumeTitle: 'Do you want to resume the experience?',
    resumeText: 'The page was reloaded while you were in the 3D tour.',
    resumeAccept: 'Resume',
    hudGuide: "I'll walk with you. Use WASD or drag to look around.",
    hudGuideTouch: 'Use the joystick to move and drag to look around.',
    hudRotate: 'Rotate your phone to tour the campus in landscape',
    hudRotateContinue: 'Continue in portrait',
    hudDismiss: 'Dismiss message',
    hudQuality: 'Graphics quality',
    hudDebug: 'Debug',
    qualityTitle: 'Graphics quality',
    qualityHigh: 'High',
    qualityHighHint: 'Clouds and day cycle',
    qualityMedium: 'Medium',
    qualityMediumHint: 'Light sky and shadows',
    qualityLow: 'Low',
    qualityLowHint: 'The lightest',
    qualityAdvice: 'If the experience closes, turns black or runs slowly, lower the quality.',
    qualityReloadNote: 'Changing it reloads the experience and you can continue where you were.',
    turnstileUnavailable: 'The security check is not available right now.',
    turnstileBlocked: 'The security check could not load. Check your connection or turn off the content blocker on this page.',
    turnstileFailed: 'The security check could not be completed. Try again.',
    turnstileUnsupported: 'Your browser does not support the security check. Update it or use another one.',
    turnstileRetry: 'Try again',
    conversionTitle: 'Thanks for touring RIWI Barranquilla with our Astronaut Fox!',
    conversionSubtitle: 'You completed the campus tour. Choose how to continue your RIWI story.',
    conversionContinue: 'Keep exploring the campus',
  },
};
