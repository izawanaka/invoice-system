-- Rollback migrasi 002 (IA-01 K2). Tidak menyentuh baris invoice/transaksi baru.
BEGIN;
SET LOCAL search_path = public;
SET LOCAL lock_timeout = '5s';

CREATE OR REPLACE VIEW v_invoice_outstanding AS
 SELECT bu.kode, i.no_invoice, i.tgl_invoice, i.customer, i.site, i.grand_total, i.satuan, i.status,
    (CURRENT_DATE - i.tgl_invoice) AS hari_outstanding
   FROM (invoices i JOIN badan_usaha bu ON ((bu.id = i.badan_usaha_id)))
  WHERE ((i.status)::text <> 'paid'::text)
  ORDER BY i.tgl_invoice;

CREATE OR REPLACE VIEW v_invoice_bulanan AS
 SELECT bu.kode, bu.nama AS badan_usaha,
    (date_trunc('month'::text, (i.tgl_invoice)::timestamp with time zone))::date AS bulan,
    count(*) AS jumlah_invoice, sum(i.total_qty) AS total_qty, min((i.satuan)::text) AS satuan,
    sum(i.sub_total) AS total_sub, sum(i.ppn) AS total_ppn, sum(i.grand_total) AS total_grand
   FROM (invoices i JOIN badan_usaha bu ON ((bu.id = i.badan_usaha_id)))
  GROUP BY bu.kode, bu.nama, (date_trunc('month'::text, (i.tgl_invoice)::timestamp with time zone));

CREATE UNIQUE INDEX IF NOT EXISTS uq_invoices_bu_seq ON public.invoices USING btree (badan_usaha_id, seq_no);

UPDATE bap SET satuan = 'kg', tgl_bap = DATE '2026-12-10'
 WHERE id = 226 AND no_bap = '001/NSR-SBS/12/2026' AND satuan = 'm3' AND tgl_bap = DATE '2026-12-04';
COMMIT;
