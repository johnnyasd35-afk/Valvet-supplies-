const IMAGE_BASE_URL = window.VELVET_IMAGE_BASE_URL || '/images/products';
// Map real photos for all 191 SKUs using SKU filenames (e.g. VLV-001.webp .. VLV-191.webp)
// or exact CDN URLs in products.json / PostgreSQL products.image_url.
function resolveProductImage(product) {
  if (product.image_url && /^https?:\/\//i.test(product.image_url)) return product.image_url;
  return `${IMAGE_BASE_URL}/${product.sku}.webp`;
}

async function submitOrderRequest(customerData, items) {
  const res = await fetch('/api/orders/submit', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ ...customerData, items })
  });
  if (!res.ok) throw new Error('Order submission failed');
  return res.json();
}
