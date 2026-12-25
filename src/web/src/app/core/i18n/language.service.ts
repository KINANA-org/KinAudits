import { DOCUMENT } from '@angular/common';
import { Injectable, computed, inject, signal } from '@angular/core';
import { TranslateService } from '@ngx-translate/core';

export type Lang = 'ar' | 'en';
const STORAGE_KEY = 'ra.lang';
const THEME_KEY = 'ra.theme';

/**
 * Arabic is the primary language of the legacy system (field data and master data
 * are bilingual: xxxName / xxxNameEN). The UI switches direction with the language.
 */
@Injectable({ providedIn: 'root' })
export class LanguageService {
  private readonly translate = inject(TranslateService);
  private readonly doc = inject(DOCUMENT);

  readonly lang = signal<Lang>((localStorage.getItem(STORAGE_KEY) as Lang) || 'ar');
  readonly dir = computed(() => (this.lang() === 'ar' ? 'rtl' : 'ltr'));
  readonly dark = signal(localStorage.getItem(THEME_KEY) === 'dark');

  init(): void {
    this.translate.addLangs(['ar', 'en']);
    this.apply(this.lang());
    this.applyTheme(this.dark());
  }

  toggle(): void {
    this.apply(this.lang() === 'ar' ? 'en' : 'ar');
  }

  toggleTheme(): void {
    this.applyTheme(!this.dark());
  }

  /** Picks the Arabic or English variant of a bilingual record field. */
  pick(ar: string | null | undefined, en: string | null | undefined): string {
    return (this.lang() === 'ar' ? ar || en : en || ar) ?? '';
  }

  private apply(lang: Lang): void {
    this.lang.set(lang);
    localStorage.setItem(STORAGE_KEY, lang);
    this.translate.use(lang);
    const html = this.doc.documentElement;
    html.lang = lang;
    html.dir = lang === 'ar' ? 'rtl' : 'ltr';
  }

  private applyTheme(dark: boolean): void {
    this.dark.set(dark);
    localStorage.setItem(THEME_KEY, dark ? 'dark' : 'light');
    this.doc.documentElement.classList.toggle('dark', dark);
    // Syncfusion's Material 3 theme switches its colour variables on this class (src/syncfusion-theme.scss).
    this.doc.documentElement.classList.toggle('e-dark-mode', dark);
  }
}
