import { lazy, Suspense } from 'react';
import { Navigate, Route, Routes } from 'react-router-dom';
import AdminLayout from './AdminLayout';
import { AdminPreferencesProvider } from './AdminPreferences';
import { AdminSessionProvider } from './AdminSession';
import './admin.css';

const LoginPage = lazy(() => import('./pages/LoginPage'));
const ExperienceMetricsPage = lazy(() => import('./pages/ExperienceMetricsPage'));
const AssistantMetricsPage = lazy(() => import('./pages/AssistantMetricsPage'));
const PartnersPage = lazy(() => import('./pages/PartnersPage'));
const ScreensPage = lazy(() => import('./pages/ScreensPage'));

/** Admin panel. Every view except the login is a child of the guarded layout and is downloaded on demand. */
export default function AdminApp() {
  return (
    <AdminPreferencesProvider>
      <AdminSessionProvider>
        <Routes>
          <Route path="login" element={<Suspense fallback={null}><LoginPage /></Suspense>} />
          <Route element={<AdminLayout />}>
            <Route index element={<ExperienceMetricsPage />} />
            <Route path="assistant" element={<AssistantMetricsPage />} />
            <Route path="screens" element={<ScreensPage />} />
            <Route path="partners" element={<PartnersPage />} />
          </Route>
          <Route path="*" element={<Navigate to="/admin" replace />} />
        </Routes>
      </AdminSessionProvider>
    </AdminPreferencesProvider>
  );
}
