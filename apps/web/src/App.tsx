import { Suspense, lazy } from 'react';
import { Navigate, Route, Routes } from 'react-router-dom';
import AdminBootSkeleton from './admin/AdminBootSkeleton';
import HomePage from './pages/HomePage';

/** The panel loads on demand, so the landing stays light in the mobile browsers of the social networks. */
const AdminApp = lazy(() => import('./admin/AdminApp'));

/** Test bench of Turnstile. It only exists in development and never reaches the build. */
const TurnstileTestPage = import.meta.env.DEV ? lazy(() => import('./pages/TurnstileTestPage')) : null;

export default function App() {
  return (
    <Routes>
      <Route path="/" element={<HomePage />} />
      <Route
        path="/admin/*"
        element={
          <Suspense fallback={<AdminBootSkeleton />}>
            <AdminApp />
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
