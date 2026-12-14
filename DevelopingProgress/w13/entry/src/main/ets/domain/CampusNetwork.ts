import { campusUrlAllowed } from './Campus';

// No general third-party CDN exception: new dependencies require an explicit review.
export function campusResourceAllowed(url: string, mainFrame: boolean): boolean {
  if (campusUrlAllowed(url)) { return true; }
  return !mainFrame && /^(data:|blob:|about:blank$)/i.test(url);
}
