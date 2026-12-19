using Microsoft.Extensions.DependencyInjection;

namespace KinAudits.Application;

public static class DependencyInjection
{
    /// <summary>Registers every concrete class in this assembly whose name ends in "Service" against its matching interface.</summary>
    public static IServiceCollection AddApplication(this IServiceCollection services)
    {
        var types = typeof(DependencyInjection).Assembly.GetTypes()
            .Where(t => t is { IsClass: true, IsAbstract: false } && t.Name.EndsWith("Service"));
        foreach (var impl in types)
        {
            var contract = impl.GetInterfaces().FirstOrDefault(i => i.Name == "I" + impl.Name);
            if (contract is not null) services.AddScoped(contract, impl);
        }
        return services;
    }
}
