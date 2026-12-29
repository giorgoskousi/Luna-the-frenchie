/** JSON requests to our own server. Failures throw an error with .status and .code. */
export async function api(path, { method = "GET", body } = {}) {
  const response = await fetch(path, {
    method,
    cache: "no-store",
    headers: body ? { "Content-Type": "application/json" } : undefined,
    body: body ? JSON.stringify(body) : undefined,
  });
  const data = response.status === 204 ? null : await response.json().catch(() => null);
  if (!response.ok) {
    throw Object.assign(new Error(`${method} ${path}: ${response.status}`), {
      status: response.status,
      code: typeof data?.detail === "string" ? data.detail : null,
    });
  }
  return data;
}
