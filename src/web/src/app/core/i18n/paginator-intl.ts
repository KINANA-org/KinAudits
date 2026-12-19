import { Injectable, effect, inject } from '@angular/core';
import { MatPaginatorIntl } from '@angular/material/paginator';
import { LanguageService } from './language.service';

/** Arabic / English paginator labels that follow the language switch. */
@Injectable()
export class LocalizedPaginatorIntl extends MatPaginatorIntl {
  private readonly lang = inject(LanguageService);

  constructor() {
    super();
    effect(() => {
      const ar = this.lang.lang() === 'ar';
      this.itemsPerPageLabel = ar ? 'عدد السجلات بالصفحة:' : 'Items per page:';
      this.nextPageLabel = ar ? 'الصفحة التالية' : 'Next page';
      this.previousPageLabel = ar ? 'الصفحة السابقة' : 'Previous page';
      this.firstPageLabel = ar ? 'الصفحة الأولى' : 'First page';
      this.lastPageLabel = ar ? 'الصفحة الأخيرة' : 'Last page';
      this.getRangeLabel = (page, size, length) => {
        if (length === 0) return ar ? '0 من 0' : '0 of 0';
        const start = page * size + 1;
        const end = Math.min((page + 1) * size, length);
        return ar ? `${start} – ${end} من ${length}` : `${start} – ${end} of ${length}`;
      };
      this.changes.next();
    });
  }
}
