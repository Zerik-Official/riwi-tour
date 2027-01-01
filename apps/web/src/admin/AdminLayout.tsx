import { Suspense, useState } from 'react';
import { Link, Navigate, NavLink, Outlet, useLocation } from 'react-router-dom';
import { Box, ExternalLink, Handshake, LogOut, type LucideIcon, MessagesSquare, MonitorPlay } from 'lucide-react';
import RiwiLogo from '../components/RiwiLogo';
import type { AdminCopy } from './adminCopy';
import { useAdminPreferences } from './AdminPreferences';
import { useAdminSession } from './AdminSession';
import PreferenceControls from './components/PreferenceControls';
import { PageSkeleton, pageShape, ShellSkeleton } from './components/PanelSkeleton';
import { MessagePanel } from './components/StatusPanel';
import { errorText } from './errorText';
import type { AdminRole } from './services/adminApi';

interface Section {
  path: string;
  label: (copy: AdminCopy) => string;
  icon: LucideIcon;
  roles: readonly AdminRole[];
}

/** Sections of the panel, in the order of the menu, with the roles that can open them. */
const SECTIONS: readonly Section[] = [
  { path: '/admin', label: (copy) => copy.experience, icon: Box, roles: ['admin', 'analyst'] },
  { path: '/admin/assistant', label: (copy) => copy.assistant, icon: MessagesSquare, roles: ['admin', 'analyst'] },
  { path: '/admin/screens', label: (copy) => copy.screens, icon: MonitorPlay, roles: ['admin'] },
  { path: '/admin/partners', label: (copy) => copy.partners, icon: Handshake, roles: ['admin'] },
];

/**
 * Frame of the panel and guard of its routes: until the backend confirms the session, no view is rendered and no
 * admin request is made.
 */
export default function AdminLayout() {
  const { session, check, signOut } = useAdminSession();
  const { copy } = useAdminPreferences();
  const location = useLocation();
  const [leaving, setLeaving] = useState(false);
  const [signOutFailed, setSignOutFailed] = useState(false);

  if (session.status === 'checking') return <ShellSkeleton label={copy.checking} shape={pageShape(location.pathname)} />;
  if (session.status === 'anonymous') {
    return <Navigate to="/admin/login" replace state={{ from: location.pathname + location.search }} />;
  }
  if (session.status === 'unavailable') {
    return (
      <MessagePanel title={copy.panel} text={errorText(session.error, copy)} alert>
        <div className="adm-actions">
          <button type="button" className="adm-button" onClick={check}>{copy.retry}</button>
          <Link to="/" className="adm-button adm-button-quiet">{copy.toSite}</Link>
        </div>
      </MessagePanel>
    );
  }

  const { user } = session;
  const current = SECTIONS.find(({ path }) => path === location.pathname);
  const allowed = !current || current.roles.includes(user.role);

  const leave = async () => {
    setLeaving(true);
    setSignOutFailed(false);
    try {
      await signOut();
    } catch {
      setSignOutFailed(true);
      setLeaving(false);
    }
  };

  return (
    <div className="adm-shell">
      <header className="adm-rail">
        <Link to="/admin" className="adm-rail-logo" aria-label={copy.panel}>
          <RiwiLogo variant="white" size={26} />
        </Link>
        <nav aria-label={copy.nav}>
          {SECTIONS.filter(({ roles }) => roles.includes(user.role)).map(({ path, label, icon: Icon }) => (
            <NavLink key={path} to={path} end>
              <Icon aria-hidden="true" />
              {label(copy)}
            </NavLink>
          ))}
        </nav>
        <div className="adm-rail-foot">
          <PreferenceControls />
          <Link to="/" className="adm-rail-link">
            <ExternalLink aria-hidden="true" />
            {copy.toSite}
          </Link>
          <div className="adm-account">
            <p>
              <strong title={user.email}>{user.name ?? user.email}</strong>
              <span>{copy.roles[user.role]}</span>
            </p>
            <button
              type="button"
              className="adm-icon-button"
              disabled={leaving}
              aria-label={copy.signOut}
              title={copy.signOut}
              onClick={() => void leave()}
            >
              <LogOut aria-hidden="true" />
            </button>
          </div>
          {signOutFailed && <p role="alert" className="adm-rail-error">{copy.signOutFailed}</p>}
        </div>
      </header>
      <main className="adm-main">
        {allowed ? (
          <Suspense fallback={<PageSkeleton label={copy.loading} shape={pageShape(location.pathname)} />}>
            <Outlet />
          </Suspense>
        ) : (
          <MessagePanel title={copy.forbiddenTitle} text={copy.forbiddenText} />
        )}
      </main>
    </div>
  );
}
