-- IA-01 K2 migrasi 002 (18 Des 2026). Satu transaksi, idempoten, nilai lama dijaga.
-- K2-06: view jumlah/outstanding tidak menghitung invoice batal. iop_invoice_ppn SENGAJA tidak diubah.
-- T-19 : hapus index unik ganda (uq_invoices_bu_seq); constraint uq_seq_per_badu tetap.
-- K2-05: ledger bap id 226 (001/NSR-SBS/12/2026) -> satuan m3, tgl_bap 2026-12-04 (sumber: nota 61 + item invoice 119).
BEGIN;
SET LOCAL search_path = public;
SET LOCAL lock_timeout = '5s';

CREATE OR REPLACE VIEW v_invoice_outstanding AS
 SELECT bu.kode, i.no_invoice, i.tgl_invoice, i.customer, i.site, i.grand_total, i.satuan, i.status,
    (CURRENT_DATE - i.tgl_invoice) AS hari_outstanding
   FROM (invoices i JOIN badan_usaha bu ON ((bu.id = i.badan_usaha_id)))
  WHERE ((i.status)::text <> 'paid'::text) AND i.dibatalkan_at IS NULL
  ORDER BY i.tgl_invoice;

CREATE OR REPLACE VIEW v_invoice_bulanan AS
 SELECT bu.kode, bu.nama AS badan_usaha,
    (date_trunc('month'::text, (i.tgl_invoice)::timestamp with time zone))::date AS bulan,
    count(*) AS jumlah_invoice, sum(i.total_qty) AS total_qty, min((i.satuan)::text) AS satuan,
    sum(i.sub_total) AS total_sub, sum(i.ppn) AS total_ppn, sum(i.grand_total) AS total_grand
   FROM (invoices i JOIN badan_usaha bu ON ((bu.id = i.badan_usaha_id)))
  WHERE i.dibatalkan_at IS NULL
  GROUP BY bu.kode, bu.nama, (date_trunc('month'::text, (i.tgl_invoice)::timestamp with time zone));

DO $m$
BEGIN
  -- penjaga: constraint pengganti harus ada sebelum index ganda dibuang
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'uq_seq_per_badu') THEN
    RAISE EXCEPTION 'constraint uq_seq_per_badu tidak ada -- migrasi dibatalkan';
  END IF;
END $m$;
DROP INDEX IF EXISTS uq_invoices_bu_seq;

DO $m$
DECLARE n int;
BEGIN
  UPDATE bap SET satuan = 'm3', tgl_bap = DATE '2026-12-04'
   WHERE id = 226 AND no_bap = '001/NSR-SBS/12/2026' AND satuan = 'kg'
     AND total_qty = 170.100 AND tgl_bap = DATE '2026-12-10';
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n = 0 AND NOT EXISTS (SELECT 1 FROM bap WHERE id = 226 AND satuan = 'm3' AND tgl_bap = DATE '2026-12-04') THEN
    RAISE NOTICE 'ledger 226 tidak sesuai nilai lama maupun nilai baru -- dilewati, periksa manual';
  END IF;
  RAISE NOTICE 'ledger 226 diubah: % baris', n;
END $m$;
COMMIT;
