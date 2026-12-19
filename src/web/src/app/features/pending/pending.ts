import { Component } from '@angular/core';
import { MatIconModule } from '@angular/material/icon';
import { TranslatePipe } from '@ngx-translate/core';

/** Placeholder for screens whose API module is still being ported (planning, reports, client portal). */
@Component({
  selector: 'ra-pending',
  imports: [MatIconModule, TranslatePipe],
  template: `
    <div class="page">
      <div class="card empty">
        <mat-icon>construction</mat-icon>
        <h2>{{ 'pending.title' | translate }}</h2>
        <p>{{ 'pending.body' | translate }}</p>
      </div>
    </div>
  `,
  styles: `.empty { text-align: center; padding: 48px; } mat-icon { font-size: 48px; width: 48px; height: 48px; }`,
})
export class Pending {}
