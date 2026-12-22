// The Firestore emulator answers queries that production refuses because an
// index is missing. This checks every query the functions send during the
// tests against firestore.indexes.json.
import { readFileSync } from 'node:fs';
import { Query } from 'firebase-admin/firestore';

interface Index {
  collectionGroup: string;
  fields: { fieldPath: string; order: string }[];
}
const { indexes } = JSON.parse(
  readFileSync(new URL('../../../firestore.indexes.json', import.meta.url), 'utf8'),
) as { indexes: Index[] };

const flip = (o: string) => (o === 'ASCENDING' ? 'DESCENDING' : 'ASCENDING');

/** The missing index of a query, or null. Fields named __name__ are implied. */
export function missingIndex(q: any): string | null {
  const filters: any[] = q.where?.compositeFilter ? q.where.compositeFilter.filters : q.where ? [q.where] : [];
  const equal = new Set<string>();
  const ranges = new Set<string>();
  for (const f of filters) {
    if (!f.fieldFilter) throw new Error(`unknown filter ${JSON.stringify(f)}`);
    (f.fieldFilter.op === 'EQUAL' ? equal : ranges).add(f.fieldFilter.field.fieldPath);
  }
  const order = (q.orderBy ?? [])
    .map((o: any) => ({ fieldPath: o.field.fieldPath, order: o.direction }))
    .filter((o: any) => o.fieldPath !== '__name__' && !equal.has(o.fieldPath));
  for (const r of ranges) {
    if (r !== '__name__' && !order.some((o: any) => o.fieldPath === r)) order.push({ fieldPath: r, order: 'ASCENDING' });
  }
  // Single-field indexes exist by themselves and can be merged for equality.
  if (order.length === 0 || (order.length === 1 && equal.size === 0)) return null;
  const group = q.from[0].collectionId;
  const fits = indexes.some((index) => {
    if (index.collectionGroup !== group || index.fields.length !== equal.size + order.length) return false;
    const head = index.fields.slice(0, equal.size);
    const tail = index.fields.slice(equal.size);
    return (
      head.every((f) => equal.has(f.fieldPath)) &&
      [(o: string) => o, flip].some((turn) =>
        tail.every((f, i) => f.fieldPath === order[i].fieldPath && f.order === turn(order[i].order)),
      )
    );
  });
  return fits ? null : `${group}: ${[...equal].join(', ')} | ${order.map((o: any) => `${o.fieldPath} ${o.order}`).join(', ')}`;
}

const proto = Query.prototype as any;
const toProto = proto.toProto;
proto.toProto = function (...args: unknown[]) {
  const request = toProto.apply(this, args);
  const missing = request.structuredQuery && missingIndex(request.structuredQuery);
  if (missing) throw new Error(`firestore.indexes.json has no index for ${missing}`);
  return request;
};
