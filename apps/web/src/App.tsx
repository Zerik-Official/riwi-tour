import { Suspense, lazy } from 'react';
import { Navigate, Route, Routes } from 'react-router-dom';
import HomePage from './pages/HomePage';

// El dashboard (Recharts) carga bajo demanda: la landing pública queda ligera
// para navegadores móviles de Instagram/TikTok.
const AdminDashboard = lazy(() => import('./pages/AdminDashboard'));

// Página de prueba de Turnstile: solo existe en desarrollo y no llega al build.
const TurnstileTestPage = import.meta.env.DEV ? lazy(() => import('./pages/TurnstileTestPage')) : null;

export default function App() {
  return (
    <Routes>
      <Route path="/" element={<HomePage />} />
      <Route
        path="/admin"
        element={
          <Suspense
            fallback={
              <div className="flex min-h-screen items-center justify-center bg-[#f8f9fa] font-sans text-sm font-semibold text-[#697077]">
                Cargando panel de analítica…
              </div>
            }
          >
            <AdminDashboard />
          </Suspense>
        }
      />
      {TurnstileTestPage && (
        <Route
          path="/dev/turnstile"
          element={
            <Suspense fallback={null}>
              <TurnstileTestPage />
            </Suspense>
          }
        />
      )}
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  );
}
