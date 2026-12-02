document.addEventListener("DOMContentLoaded", () => {
  const token = localStorage.getItem("token");
  if (!token) {
    window.location.href = "/auth/login";
    return;
  }
  document.getElementById("navUsername").textContent = localStorage.getItem("username") || "User";

  const productId = localStorage.getItem("selectedProductId");
  const productName = localStorage.getItem("selectedProductName");
  if (!productId) {
    window.location.href = "/product/retrieve";
    return;
  }
  document.getElementById("productName").textContent = productName || `Product #${productId}`;

  document.getElementById("reviewForm").addEventListener("submit", async (e) => {
    e.preventDefault();
    const msgEl = document.getElementById("message");
    const btn = document.getElementById("submitBtn");
    btn.disabled = true;

    try {
      const res = await fetch("/api/review/create", {
        method: "POST",
        headers: { "Content-Type": "application/json", Authorization: `Bearer ${token}` },
        body: JSON.stringify({
          productId,
          rating: document.getElementById("rating").value,
          reviewText: document.getElementById("reviewText").value,
        }),
      });
      const data = await res.json();

      if (data.success) {
        showMessage(msgEl, data.message, "success");
        setTimeout(() => (window.location.href = "/review/retrieve/all"), 1000);
      } else {
        showMessage(msgEl, data.message, "error"); // message comes from the DB function
        btn.disabled = false;
      }
    } catch (err) {
      showMessage(msgEl, "Cannot connect to server.", "error");
      btn.disabled = false;
    }
  });
});

function showMessage(el, msg, type) {
  el.textContent = msg;
  el.className = `message ${type}`;
}

function logout() {
  localStorage.clear();
  window.location.href = "/auth/login";
}