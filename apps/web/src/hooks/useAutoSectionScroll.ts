import { useCallback, useEffect, useRef, useState } from 'react';

interface UseAutoSectionScrollOptions {
  /** Suspends section navigation while an overlay is open. */
  disabled?: boolean;
}

const SECTION_EDGE_TOLERANCE = 1;
const WHEEL_GESTURE_GAP_MS = 180;
const WHEEL_TRANSITION_DISTANCE = 20;

function scrollToPosition(top: number) {
  const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  window.scrollTo({ top: Math.max(0, top), behavior: reducedMotion ? 'instant' : 'smooth' });
}

/** Frames sections on desktop wheel gestures and tracks native and explicit navigation. */
export function useAutoSectionScroll(
  sectionIds: readonly string[],
  { disabled = false }: UseAutoSectionScrollOptions = {},
) {
  const [activeSection, setActiveSection] = useState(0);
  const disabledRef = useRef(disabled);

  useEffect(() => {
    disabledRef.current = disabled;
  }, [disabled]);

  const scrollToSection = useCallback((id: string) => {
    if (disabledRef.current) return;
    const section = document.getElementById(id);
    if (section) scrollToPosition(window.scrollY + section.getBoundingClientRect().top);
  }, []);

  useEffect(() => {
    const desktopWheel = window.matchMedia('(min-width: 768px) and (hover: hover) and (pointer: fine)');
    let lastWheelTime = -Infinity;
    let gestureDistance = 0;
    let consumedGesture = false;
    let traversedSection = false;
    let automaticScroll = false;
    let automaticDirection = 0;
    let scrollEndTimer = 0;

    const syncActive = () => {
      let active = 0;
      sectionIds.forEach((id, index) => {
        const section = document.getElementById(id);
        if (section && section.getBoundingClientRect().top <= SECTION_EDGE_TOLERANCE) {
          active = index;
        }
      });
      setActiveSection(active);
    };

    const alignAtScrollEnd = () => {
      automaticScroll = false;
      if (!desktopWheel.matches || disabledRef.current) return;

      const viewportHeight = document.documentElement.clientHeight;
      const maxScroll = document.documentElement.scrollHeight - viewportHeight;
      if (window.scrollY >= maxScroll - SECTION_EDGE_TOLERANCE) return;
      const sections = [...sectionIds, 'footer'].flatMap((id) => {
        const element = document.getElementById(id);
        return element ? [element.getBoundingClientRect()] : [];
      });
      const current = sections.find((section) => section.top <= SECTION_EDGE_TOLERANCE && section.bottom > SECTION_EDGE_TOLERANCE);
      if (!current) return;

      const currentEnd = Math.max(current.top, current.bottom - viewportHeight);
      if (currentEnd >= -SECTION_EDGE_TOLERANCE) return;

      const next = sections.find((section) => section.top > SECTION_EDGE_TOLERANCE);
      if (!next) return;
      const adjustment = Math.abs(currentEnd) <= next.top ? currentEnd : next.top;
      const focused = document.activeElement;
      if (focused instanceof HTMLElement && focused.matches(':focus-visible')) {
        const bounds = focused.getBoundingClientRect();
        if (bounds.top - adjustment < 80 || bounds.bottom - adjustment > viewportHeight) return;
      }

      automaticScroll = true;
      automaticDirection = Math.sign(adjustment);
      scrollToPosition(window.scrollY + adjustment);
    };

    const supportsScrollEnd = 'onscrollend' in window;
    const handleScroll = () => {
      syncActive();
      if (!supportsScrollEnd) {
        window.clearTimeout(scrollEndTimer);
        scrollEndTimer = window.setTimeout(alignAtScrollEnd, WHEEL_GESTURE_GAP_MS);
      }
    };

    const handleWheel = (event: WheelEvent) => {
      const target = event.target;
      if (!desktopWheel.matches || disabledRef.current || event.defaultPrevented || !event.cancelable ||
        event.ctrlKey || event.metaKey || event.shiftKey || Math.abs(event.deltaY) <= Math.abs(event.deltaX) ||
        (target instanceof Element && target.closest('[data-riwi-assistant], [aria-modal="true"], textarea, select, input'))) {
        return;
      }

      if (automaticScroll) {
        if (Math.sign(event.deltaY) === automaticDirection) {
          event.preventDefault();
          return;
        }
        automaticScroll = false;
        window.scrollTo({ top: window.scrollY, behavior: 'instant' });
      }

      if (event.timeStamp - lastWheelTime > WHEEL_GESTURE_GAP_MS) {
        gestureDistance = 0;
        consumedGesture = false;
        traversedSection = false;
      }
      lastWheelTime = event.timeStamp;
      if (consumedGesture) {
        event.preventDefault();
        return;
      }

      const sections = [...sectionIds, 'footer'].flatMap((id) => {
        const element = document.getElementById(id);
        return element ? [element.getBoundingClientRect()] : [];
      });
      const viewportHeight = document.documentElement.clientHeight;
      const maxScroll = document.documentElement.scrollHeight - viewportHeight;
      let position = sections.length - 1;
      const footer = sections[position];
      const footerFullyVisible = footer && footer.top >= 0 &&
        footer.bottom <= viewportHeight + SECTION_EDGE_TOLERANCE &&
        window.scrollY >= maxScroll - SECTION_EDGE_TOLERANCE;
      if (!footerFullyVisible) {
        while (position >= 0 && sections[position].top > SECTION_EDGE_TOLERANCE) position--;
      }
      const current = sections[position];
      if (!current) return;

      const forward = event.deltaY > 0;
      const distanceToEdge = forward ? current.bottom - viewportHeight : -current.top;
      const wheelUnit = event.deltaMode === WheelEvent.DOM_DELTA_PAGE ? viewportHeight
        : event.deltaMode === WheelEvent.DOM_DELTA_LINE ? 16 : 1;
      const wheelDistance = Math.abs(event.deltaY) * wheelUnit;

      if (distanceToEdge > SECTION_EDGE_TOLERANCE) {
        traversedSection = true;
        if (wheelDistance >= distanceToEdge) {
          event.preventDefault();
          window.scrollTo({
            top: window.scrollY + (forward ? distanceToEdge : -distanceToEdge),
            behavior: 'instant',
          });
        }
        return;
      }

      const next = sections[position + (forward ? 1 : -1)];
      if (!next) return;

      event.preventDefault();
      if (traversedSection) return;
      gestureDistance += wheelDistance;
      if (gestureDistance < WHEEL_TRANSITION_DISTANCE) return;

      consumedGesture = true;
      const destination = forward ? next.top : Math.max(next.top, next.bottom - viewportHeight);
      automaticScroll = true;
      automaticDirection = Math.sign(destination);
      scrollToPosition(window.scrollY + destination);
    };

    window.addEventListener('wheel', handleWheel, { passive: false });
    window.addEventListener('scroll', handleScroll, { passive: true });
    if (supportsScrollEnd) window.addEventListener('scrollend', alignAtScrollEnd);
    window.addEventListener('resize', syncActive);
    syncActive();
    return () => {
      window.removeEventListener('wheel', handleWheel);
      window.removeEventListener('scroll', handleScroll);
      if (supportsScrollEnd) window.removeEventListener('scrollend', alignAtScrollEnd);
      window.clearTimeout(scrollEndTimer);
      window.removeEventListener('resize', syncActive);
    };
  }, [sectionIds]);

  return { activeSection, scrollToSection };
}
