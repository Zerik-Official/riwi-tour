import { Skeleton, SkeletonView } from '../../components/Skeleton';

const list = (length: number) => Array.from({ length }, (_, index) => index);

export type PageShape = 'report' | 'partners' | 'screens';

interface PageSkeletonProps {
  label: string;
  shape: PageShape;
  /** Whether the title of the page is also on its way. */
  hasHead?: boolean;
}

/** Page of the panel while its data arrives, with the layout the page will have. */
export function PageSkeleton({ label, shape, hasHead = true }: PageSkeletonProps) {
  return (
    <SkeletonView label={label}>
      {hasHead && (
        <div className="adm-page-head">
          <div className="adm-skeleton-lines">
            <Skeleton width="15rem" height="2.1rem" />
            <Skeleton width="min(30rem, 70vw)" height="1rem" />
          </div>
          {shape !== 'screens' && <Skeleton width="10rem" height="2.75rem" />}
        </div>
      )}
      {shape === 'report' && <ReportSkeleton hasFilters={hasHead} />}
      {shape === 'partners' && (
        <div className="adm-partners adm-skeleton-body">
          {list(8).map((card) => (
            <div key={card} className="adm-partner adm-skeleton-card">
              <Skeleton height="132px" />
              <Skeleton width="60%" height="1.1rem" />
              <Skeleton width="80%" height=".9rem" />
              <Skeleton height="2.25rem" />
            </div>
          ))}
        </div>
      )}
      {shape === 'screens' && list(2).map((room) => (
        <div key={room} className="adm-room">
          <Skeleton width="11rem" height="1.3rem" />
          <div className="adm-stations">
            {list(4).map((station) => (
              <div key={station} className="adm-station">
                <Skeleton className="adm-skeleton-screen" />
                <Skeleton width="55%" height="1.1rem" />
                <Skeleton height="2.25rem" />
              </div>
            ))}
          </div>
        </div>
      ))}
    </SkeletonView>
  );
}

function ReportSkeleton({ hasFilters }: { hasFilters: boolean }) {
  return (
    <>
      {hasFilters && <div className="adm-filters"><Skeleton width="min(34rem, 80vw)" height="2.75rem" /></div>}
      <div className="adm-report">
        <div className="adm-figures">
          {list(5).map((figure) => (
            <div key={figure} className="adm-skeleton-lines">
              <Skeleton width="70%" height=".9rem" />
              <Skeleton width="50%" height="1.8rem" />
            </div>
          ))}
        </div>
        <div className="adm-blocks">
          {list(3).map((block) => (
            <div key={block} className={`adm-block adm-skeleton-lines ${block === 0 ? 'adm-block-wide' : ''}`}>
              <Skeleton width="12rem" height="1.2rem" />
              <Skeleton height={block === 0 ? '240px' : '160px'} />
            </div>
          ))}
        </div>
      </div>
    </>
  );
}

/** The whole panel while the session is checked: its rail and a page. */
export function ShellSkeleton({ label, shape }: { label: string; shape: PageShape }) {
  return (
    <div className="adm-shell">
      <div className="adm-rail" aria-hidden="true">
        <Skeleton width="6rem" height="1.6rem" className="adm-rail-logo" />
        <div className="adm-skeleton-lines">
          {list(4).map((section) => <Skeleton key={section} height="2.5rem" width="min(100%, 12rem)" />)}
        </div>
      </div>
      <div className="adm-main"><PageSkeleton label={label} shape={shape} /></div>
    </div>
  );
}

/** Sign-in page before its code or the answer about the session arrive. */
export function LoginSkeleton({ label }: { label: string }) {
  return (
    <div className="adm-login">
      <div className="adm-login-scene" />
      <SkeletonView label={label} className="adm-skeleton-login">
        <Skeleton width="7rem" height="2rem" />
        <Skeleton width="80%" height="2rem" />
        <Skeleton height="1rem" />
        <Skeleton height="3rem" />
        <Skeleton height="3rem" />
        <Skeleton height="65px" />
        <Skeleton height="3rem" />
      </SkeletonView>
    </div>
  );
}

/** Layout of the page at an address of the panel. */
export function pageShape(path: string): PageShape {
  if (path.endsWith('/partners')) return 'partners';
  return path.endsWith('/screens') ? 'screens' : 'report';
}
