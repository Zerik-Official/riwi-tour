import { lazy, Suspense } from 'react';
import { Navigate, Route, Routes } from 'react-router-dom';
import AdminLayout from './AdminLayout';
import { AdminPreferencesProvider } from './AdminPreferences';
import { AdminSessionProvider } from './AdminSession';
import './admin.css';

const LoginPage = lazy(() => import('./pages/LoginPage'));
const ExperiencePage = lazy(() => import('../pages/AdminDashboard'));

/** Admin panel. Every view except the login is a child of the guarded layout and is downloaded on demand. */
export default function AdminApp() {
  return (
    <AdminPreferencesProvider>
      <AdminSessionProvider>
        <Routes>
          <Route path="login" element={<Suspense fallback={null}><LoginPage /></Suspense>} />
          <Route element={<AdminLayout />}>
            <Route index element={<ExperiencePage />} />
          </Route>
          <Route path="*" element={<Navigate to="/admin" replace />} />
        </Routes>
      </AdminSessionProvider>
    </AdminPreferencesProvider>
  );
}
