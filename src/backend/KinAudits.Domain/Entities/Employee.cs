using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Employee
{
    public long EmployeeId { get; set; }

    public long? SupervisorId { get; set; }

    public string EmployeeName { get; set; } = null!;

    public string? IdNo { get; set; }

    public string UserSecId { get; set; } = null!;

    public string? Address { get; set; }

    public string MobileNo1 { get; set; } = null!;

    public string? MobileNo2 { get; set; }

    public string? Company { get; set; }

    public string? Email { get; set; }

    public string? JobTitle { get; set; }

    public string? Qualification { get; set; }

    public DateOnly? HiringDate { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Employee> InverseSupervisor { get; set; } = new List<Employee>();

    public virtual Employee? Supervisor { get; set; }

    public virtual ICollection<Visit> Visits { get; set; } = new List<Visit>();
}
