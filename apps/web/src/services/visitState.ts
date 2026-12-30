/** Set once the page opened the experience in this tab. */
const SEEN_KEY = 'riwi_experience_seen';

/** Set while the visitor is inside the experience, so a reload can offer to go back to it. */
const INSIDE_KEY = 'riwi_experience_inside';

function read(key: string): boolean {
  try {
    return sessionStorage.getItem(key) !== null;
  } catch {
    return false;
  }
}

function write(key: string, value: boolean): void {
  try {
    if (value) sessionStorage.setItem(key, '1');
    else sessionStorage.removeItem(key);
  } catch {
    /* Without storage every load is a first visit. */
  }
}

/** Whether the page has not opened the experience yet in this tab. */
export function isFirstVisit(): boolean {
  return !read(SEEN_KEY);
}

/** Remembers that this tab already opened the experience. */
export function markVisited(): void {
  write(SEEN_KEY, true);
}

/** Remembers whether the visitor is inside the experience. */
export function markInside(inside: boolean): void {
  write(INSIDE_KEY, inside);
}

/** Whether the visitor reloaded the page while they were inside the experience. */
export function wasReloadedInside(): boolean {
  const [navigation] = performance.getEntriesByType('navigation') as PerformanceNavigationTiming[];
  return navigation?.type === 'reload' && read(INSIDE_KEY);
}
