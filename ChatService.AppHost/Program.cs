var builder = DistributedApplication.CreateBuilder(args);

// Redis cache — uncomment when you need caching, presence, or pub/sub
// var cache = builder.AddRedis("cache");

var messaging = builder.AddRabbitMQ("messaging").WithManagementPlugin();

builder.AddProject<Projects.ChatService>("chatservice")
    .WithReference(messaging);
//     .WithReference(cache)
//     .WaitFor(cache);

builder.AddProject<Projects.ChatService_Worker>("chatworker")
    .WithReference(messaging);

builder.Build().Run();
