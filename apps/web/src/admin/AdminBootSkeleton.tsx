import { useLocation } from 'react-router-dom';
import { Skeleton, SkeletonView } from '../components/Skeleton';
import { initialTheme } from './adminTheme';

const LABEL = 'Cargando el panel';

/** First view of the panel, before its code and styles arrive. It is part of the landing, so it does not use them. */
export default function AdminBootSkeleton() {
  const { pathname } = useLocation();
  const isLogin = pathname.endsWith('/login');
  const page = initialTheme() === 'dark' ? 'bg-[#0e1330] text-white' : 'bg-[#f4f5fa] text-[#171e4a]';

  return (
    <SkeletonView
      label={LABEL}
      className={`grid min-h-dvh ${page} ${isLogin ? 'min-[961px]:grid-cols-[1.1fr_1fr]' : 'grid-rows-[auto_1fr] min-[961px]:grid-cols-[236px_1fr] min-[961px]:grid-rows-none'}`}
    >
      <div className={`bg-[#171e4a] text-white ${isLogin ? 'hidden min-[961px]:block' : 'grid content-start gap-4 px-6 py-6'}`}>
        {!isLogin && [0, 1, 2, 3, 4].map((row) => <Skeleton key={row} height={row ? '2.5rem' : '1.6rem'} width={row ? '100%' : '6rem'} className={row ? 'hidden min-[961px]:block' : ''} />)}
      </div>
      <div className={isLogin ? 'm-auto grid w-full max-w-[400px] gap-5 p-5' : 'grid content-start gap-6 px-5 py-9 min-[961px]:px-12'}>
        <Skeleton width="60%" height="2.1rem" />
        {['1rem', '3rem', '3rem', isLogin ? '3rem' : '15rem'].map((height, row) => <Skeleton key={row} height={height} />)}
      </div>
    </SkeletonView>
  );
}
