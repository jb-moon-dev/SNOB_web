export default {
  async fetch(request, env, ctx) {
    return Response.json({
      service: "SNOB API",
      status: "running"
    });
  }
};
