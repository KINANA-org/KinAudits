import { Component, DestroyRef, OnInit, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { FormControl, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatCheckboxModule } from '@angular/material/checkbox';
import { MAT_DIALOG_DATA, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import { MatSlideToggleModule } from '@angular/material/slide-toggle';
import { TranslatePipe } from '@ngx-translate/core';
import { finalize, startWith } from 'rxjs';
import { fieldErrors } from '../../core/api/error.interceptor';
import { LanguageService } from '../../core/i18n/language.service';
import { EntityMeta, FieldDef, LookupItem, MasterService, Row } from './master.service';

export interface MasterFormData { meta: EntityMeta; id: number | null }

/** Add / update dialog generated from the entity metadata, with cascading dropdowns. */
@Component({
  selector: 'ra-master-form',
  imports: [
    ReactiveFormsModule, TranslatePipe, MatDialogModule, MatFormFieldModule, MatInputModule, MatSelectModule,
    MatCheckboxModule, MatSlideToggleModule, MatButtonModule, MatProgressBarModule,
  ],
  template: `
    <h2 mat-dialog-title>{{ (data.id === null ? 'common.add' : 'common.edit') | translate }} — {{ lang.pick(data.meta.title, data.meta.titleEn) }}</h2>
    @if (busy()) { <mat-progress-bar mode="indeterminate" /> }
    <mat-dialog-content>
      <form [formGroup]="form" class="form-grid" (ngSubmit)="save()" id="masterForm">
        @for (f of fields; track f.name) {
          @switch (f.type) {
            @case ('Bool') {
              <mat-checkbox [formControlName]="f.name" class="full">{{ label(f) }}</mat-checkbox>
            }
            @case ('Lookup') {
              <mat-form-field>
                <mat-label>{{ label(f) }}</mat-label>
                <mat-select [formControlName]="f.name">
                  @if (!f.required) { <mat-option [value]="null">—</mat-option> }
                  @for (o of options()[f.name] ?? []; track o.id) {
                    <mat-option [value]="o.id">{{ lang.pick(o.name, o.nameEn) }}</mat-option>
                  }
                </mat-select>
                @if (errors()[f.name]; as e) { <mat-error>{{ e }}</mat-error> }
              </mat-form-field>
            }
            @case ('Multiline') {
              <mat-form-field class="full">
                <mat-label>{{ label(f) }}</mat-label>
                <textarea matInput rows="3" [formControlName]="f.name" [attr.maxlength]="f.maxLength"></textarea>
                @if (errors()[f.name]; as e) { <mat-error>{{ e }}</mat-error> }
              </mat-form-field>
            }
            @default {
              <mat-form-field>
                <mat-label>{{ label(f) }}</mat-label>
                <input matInput [formControlName]="f.name" [readonly]="f.readOnly"
                       [type]="f.type === 'Number' || f.type === 'Integer' ? 'number' : f.type === 'Email' ? 'email' : f.type === 'Date' ? 'text' : 'text'"
                       [attr.maxlength]="f.maxLength" [attr.dir]="f.type === 'Email' || f.type === 'Phone' || f.name.endsWith('En') ? 'ltr' : null" />
                @if (f.hint) { <mat-hint>{{ f.hint }}</mat-hint> }
                @if (errors()[f.name]; as e) { <mat-error>{{ e }}</mat-error> }
              </mat-form-field>
            }
          }
        }
        @if (data.id !== null && data.meta.hasActive) {
          <mat-slide-toggle formControlName="isActive" class="full">{{ 'common.active' | translate }}</mat-slide-toggle>
        }
      </form>
      @if (errors()['']; as e) { <p class="form-error">{{ e }}</p> }
    </mat-dialog-content>
    <mat-dialog-actions align="end">
      <button mat-button mat-dialog-close>{{ 'common.cancel' | translate }}</button>
      <button mat-flat-button type="submit" form="masterForm" [disabled]="busy()">{{ 'common.save' | translate }}</button>
    </mat-dialog-actions>
  `,
  styles: `
    .form-grid { min-width: min(720px, 80vw); padding-top: 8px; }
    .full { grid-column: 1 / -1; }
    .form-error { color: var(--mat-sys-error); }
  `,
})
export class MasterForm implements OnInit {
  protected readonly data = inject<MasterFormData>(MAT_DIALOG_DATA);
  protected readonly lang = inject(LanguageService);
  private readonly api = inject(MasterService);
  private readonly ref = inject(MatDialogRef<MasterForm>);
  private readonly destroyRef = inject(DestroyRef);

  protected readonly fields: FieldDef[] = this.data.meta.fields.filter((f) => f.inForm && !(f.readOnly && this.data.id === null));
  protected readonly form = new FormGroup<Record<string, FormControl>>({});
  protected readonly options = signal<Partial<Record<string, LookupItem[]>>>({});
  protected readonly errors = signal<Record<string, string>>({});
  protected readonly busy = signal(false);

  ngOnInit(): void {
    for (const f of this.fields) {
      const validators = [];
      if (f.required && f.type !== 'Bool') validators.push(Validators.required);
      if (f.maxLength) validators.push(Validators.maxLength(f.maxLength));
      if (f.type === 'Email') validators.push(Validators.email);
      if (f.pattern) validators.push(Validators.pattern(f.pattern));
      const ctrl = new FormControl(f.default ?? (f.type === 'Bool' ? false : null), validators);
      if (f.readOnly) ctrl.disable();
      this.form.addControl(f.name, ctrl);
    }
    this.form.addControl('isActive', new FormControl(true));

    // Cascades: a dependent dropdown reloads when its parent changes (and is cleared on user change).
    for (const f of this.fields.filter((x) => x.type === 'Lookup')) {
      if (f.dependsOn && this.form.controls[f.dependsOn]) {
        let first = true;
        this.form.controls[f.dependsOn].valueChanges.pipe(startWith(null), takeUntilDestroyed(this.destroyRef)).subscribe((parent) => {
          if (!first) this.form.controls[f.name].setValue(null);
          first = false;
          this.load(f, parent ?? this.form.controls[f.dependsOn!].value);
        });
      } else {
        this.load(f, undefined);
      }
    }

    if (this.data.id !== null) {
      this.busy.set(true);
      this.api.get(this.data.meta.key, this.data.id).pipe(finalize(() => this.busy.set(false))).subscribe((row) => {
        // Parents first so cascades don't wipe the children.
        const ordered = [...this.fields].sort((a, b) => Number(!!a.dependsOn) - Number(!!b.dependsOn));
        for (const f of ordered) this.form.controls[f.name].setValue(row[f.name] ?? null, { emitEvent: !!this.fields.find((c) => c.dependsOn === f.name) });
        for (const f of ordered) this.form.controls[f.name].setValue(row[f.name] ?? null, { emitEvent: false });
        this.form.controls['isActive'].setValue(row['isActive'] ?? true);
      });
    }
  }

  protected label(f: FieldDef): string {
    return this.lang.pick(f.label, f.labelEn); // mat-form-field adds the required marker
  }

  private load(f: FieldDef, parent: unknown): void {
    if (f.dependsOn && (parent === null || parent === undefined)) {
      this.options.update((o) => ({ ...o, [f.name]: [] }));
      return;
    }
    this.api.lookup(f.lookup!, f.dependsOn ? parent : undefined, this.data.id !== null).subscribe((items) =>
      this.options.update((o) => ({ ...o, [f.name]: items })),
    );
  }

  protected save(): void {
    this.form.markAllAsTouched();
    if (this.form.invalid) return;
    this.busy.set(true);
    this.errors.set({});
    const body: Row = this.form.getRawValue();
    this.api.save(this.data.meta.key, this.data.id, body).pipe(finalize(() => this.busy.set(false))).subscribe({
      next: () => this.ref.close(true),
      error: (err) => {
        const errs = fieldErrors(err);
        this.errors.set(errs);
        for (const [k, v] of Object.entries(errs)) this.form.controls[k]?.setErrors({ server: v });
      },
    });
  }
}
