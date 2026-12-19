import { NgTemplateOutlet } from '@angular/common';
import { Component, computed, inject, input, model, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatCheckboxModule } from '@angular/material/checkbox';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { TranslatePipe } from '@ngx-translate/core';
import { LanguageService } from '../../core/i18n/language.service';
import { TreeNode } from './planning.service';

/** Selected ids per tree level (level 0 = roots). */
export type TreeSelection = Set<number>[];

/**
 * Checkbox tree used by the campaign scope (legacy City → Region → District grids and Manufacturer → Brand → Product grids).
 * mode "leaves": only the last level is stored; parents are tri-state helpers (PLN-025).
 * mode "chain": every level is stored; checking a child checks its ancestors, unchecking a parent clears its descendants (PLN-026/027).
 */
@Component({
  selector: 'ra-check-tree',
  imports: [NgTemplateOutlet, FormsModule, MatCheckboxModule, MatIconModule, MatFormFieldModule, MatInputModule, TranslatePipe],
  template: `
    <mat-form-field class="filter">
      <mat-icon matPrefix>search</mat-icon>
      <mat-label>{{ 'common.search' | translate }}</mat-label>
      <input matInput [ngModel]="filter()" (ngModelChange)="filter.set($event)" />
    </mat-form-field>
    <div class="tree">
      <ng-template #branch let-nodes let-level="level" let-path="path">
        @for (n of nodes; track n.id) {
          @if (visible(n, level)) {
            <div class="row" [style.padding-inline-start.px]="level * 22">
              @if (n.children.length) {
                <button type="button" class="twisty" (click)="toggleOpen(level, n.id)">
                  <mat-icon>{{ isOpen(level, n.id) ? 'expand_more' : (lang.dir() === 'rtl' ? 'chevron_left' : 'chevron_right') }}</mat-icon>
                </button>
              } @else { <span class="twisty"></span> }
              <mat-checkbox [checked]="state(n, level) === 'all'" [indeterminate]="state(n, level) === 'some'" (change)="toggle(n, level, path, $event.checked)">
                {{ lang.pick(n.name, n.nameEn) }} @if (n.extra) { <span class="muted extra">· {{ n.extra }}</span> }
              </mat-checkbox>
              @if (n.children.length) { <span class="count muted">{{ countSelected(n, level) }}/{{ leafCount(n, level) }}</span> }
            </div>
            @if (n.children.length && (isOpen(level, n.id) || filter())) {
              <ng-container *ngTemplateOutlet="branch; context: { $implicit: n.children, level: level + 1, path: extend(path, n) }" />
            }
          }
        }
      </ng-template>
      <ng-container *ngTemplateOutlet="branch; context: { $implicit: nodes(), level: 0, path: [] }" />
      @if (!nodes().length) { <p class="muted empty">{{ 'common.noData' | translate }}</p> }
    </div>
  `,
  styles: `
    :host { display: block; }
    .filter { width: 100%; }
    .tree { max-height: 420px; overflow: auto; border: 1px solid var(--mat-sys-outline-variant); border-radius: 10px; padding: 6px 4px; }
    .row { display: flex; align-items: center; min-height: 36px; }
    .twisty { width: 28px; height: 28px; border: 0; background: none; padding: 0; cursor: pointer; color: inherit; display: inline-flex; align-items: center; justify-content: center; }
    .count { margin-inline-start: auto; padding-inline-end: 8px; font-size: 12px; }
    .extra { font-size: 12px; }
    .empty { padding: 16px; text-align: center; }
  `,
  host: { '[class.chain]': "mode() === 'chain'" },
})
export class CheckTree {
  readonly nodes = input.required<TreeNode[]>();
  readonly mode = input<'leaves' | 'chain'>('leaves');
  readonly selection = model.required<TreeSelection>();

  protected readonly lang = inject(LanguageService);
  protected readonly filter = signal('');
  private readonly open = signal(new Set<string>());
  private readonly depth = computed(() => {
    let d = 0;
    let level = this.nodes();
    while (level.length) { d++; level = level.flatMap((n) => n.children); }
    return d;
  });

  protected extend(path: TreeNode[], n: TreeNode): TreeNode[] { return [...path, n]; }

  private sel(level: number): Set<number> { return this.selection()[level] ?? new Set<number>(); }

  protected isOpen(level: number, id: number): boolean { return this.open().has(`${level}:${id}`); }
  protected toggleOpen(level: number, id: number): void {
    const s = new Set(this.open());
    const k = `${level}:${id}`;
    if (s.has(k)) s.delete(k); else s.add(k);
    this.open.set(s);
  }

  protected visible(n: TreeNode, _level: number): boolean {
    const f = this.filter().trim().toLowerCase();
    if (!f) return true;
    const match = (x: TreeNode): boolean =>
      `${x.name} ${x.nameEn ?? ''}`.toLowerCase().includes(f) || x.children.some(match);
    return match(n);
  }

  private leaves(n: TreeNode, level: number): { node: TreeNode; level: number }[] {
    return n.children.length ? n.children.flatMap((c) => this.leaves(c, level + 1)) : [{ node: n, level }];
  }

  protected leafCount(n: TreeNode, level: number): number {
    return this.mode() === 'leaves' ? this.leaves(n, level).length : n.children.length;
  }

  protected countSelected(n: TreeNode, level: number): number {
    if (this.mode() === 'leaves') return this.leaves(n, level).filter((l) => this.sel(l.level).has(l.node.id)).length;
    return n.children.filter((c) => this.sel(level + 1).has(c.id)).length;
  }

  protected state(n: TreeNode, level: number): 'all' | 'some' | 'none' {
    if (this.mode() === 'chain') {
      if (!this.sel(level).has(n.id)) return 'none';
      return 'all';
    }
    if (!n.children.length) return this.sel(level).has(n.id) ? 'all' : 'none';
    const leaves = this.leaves(n, level);
    const on = leaves.filter((l) => this.sel(l.level).has(l.node.id)).length;
    return on === 0 ? 'none' : on === leaves.length ? 'all' : 'some';
  }

  protected toggle(n: TreeNode, level: number, path: TreeNode[], checked: boolean): void {
    const next: TreeSelection = Array.from({ length: Math.max(this.depth(), this.selection().length) }, (_, i) => new Set(this.sel(i)));
    const setDescendants = (x: TreeNode, l: number, on: boolean, includeSelf: boolean) => {
      if (includeSelf) { if (on) next[l].add(x.id); else next[l].delete(x.id); }
      for (const c of x.children) setDescendants(c, l + 1, on, true);
    };
    if (this.mode() === 'leaves') {
      for (const leaf of this.leaves(n, level)) { if (checked) next[leaf.level].add(leaf.node.id); else next[leaf.level].delete(leaf.node.id); }
    } else if (checked) {
      next[level].add(n.id);
      path.forEach((p, i) => next[i].add(p.id)); // a product brings its brand and manufacturer
    } else {
      setDescendants(n, level, false, true);       // removing a manufacturer removes its brands and products
    }
    this.selection.set(next);
  }

  /** Expands every node that has a selected descendant (used when a saved scope is loaded). */
  expandSelected(): void {
    const s = new Set<string>();
    const walk = (nodes: TreeNode[], level: number): boolean => {
      let any = false;
      for (const n of nodes) {
        const below = walk(n.children, level + 1);
        if (below) s.add(`${level}:${n.id}`);
        if (below || this.sel(level).has(n.id)) any = true;
      }
      return any;
    };
    walk(this.nodes(), 0);
    this.open.set(s);
  }
}
