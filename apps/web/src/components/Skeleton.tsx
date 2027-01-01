import type { CSSProperties, ReactNode } from 'react';
import './skeleton.css';

interface SkeletonProps {
  width?: CSSProperties['width'];
  height?: CSSProperties['height'];
  className?: string;
}

/** Piece of a view that is loading, with the size of what will take its place. */
export function Skeleton({ width, height, className = '' }: SkeletonProps) {
  return <span className={`skeleton ${className}`} style={{ width, height }} aria-hidden="true" />;
}

interface SkeletonViewProps {
  /** What is loading, for screen readers. */
  label: string;
  className?: string;
  children: ReactNode;
}

/** View made of {@link Skeleton} pieces, announced once as a loading state. */
export function SkeletonView({ label, className, children }: SkeletonViewProps) {
  return (
    <div className={className} role="status">
      <span className="sr-only">{label}</span>
      {children}
    </div>
  );
}
