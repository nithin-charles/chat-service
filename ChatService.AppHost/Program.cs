var builder = DistributedApplication.CreateBuilder(args);

// Redis cache — uncomment when you need caching, presence, or pub/sub
// var cache = builder.AddRedis("cache");

builder.AddProject<Projects.ChatService>("chatservice");
//     .WithReference(cache)
//     .WaitFor(cache);

builder.Build().Run();
