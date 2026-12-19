






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Employee_Search]

@employeeName nvarchar(255) = null,
@RoleId nvarchar(128) = null,
@isActive bit = 1

AS
BEGIN
	SET NOCOUNT ON;

	if @RoleId is null 
	begin
SELECT        employees.employeeId, ISNULL(employees.supervisorId,'')'supervisorId', employees.employeeName, employees.idNo, employees.userSecId, employees.address, employees.mobileNo1, employees.mobileNo2, employees.company, 
                         employees.jobTitle, employees.qualification, employees.hiringDate, employees.isActive, employees.remarks, AspNetRoles.Name, AspNetUsers.UserName
FROM            employees INNER JOIN
                         AspNetUserRoles ON employees.userSecId = AspNetUserRoles.UserId INNER JOIN
                         AspNetRoles ON AspNetUserRoles.RoleId = AspNetRoles.Id INNER JOIN
                         AspNetUsers ON employees.userSecId = AspNetUsers.Id AND AspNetUserRoles.UserId = AspNetUsers.Id
	where( @employeeName is null or employeeName like '%' + @employeeName + '%')
	AND (@RoleId is null or AspNetUserRoles.RoleId = @RoleId)
	AND employees.isActive =@isActive
	end

	else
	begin
SELECT        employees.employeeId,ISNULL(employees.supervisorId,'')'supervisorId', employees.employeeName, employees.idNo, employees.userSecId, employees.address, employees.mobileNo1, employees.mobileNo2, employees.company, 
                         employees.jobTitle, employees.qualification, employees.hiringDate, employees.isActive, employees.remarks, AspNetRoles.Name, AspNetUsers.UserName
FROM            employees INNER JOIN
                         AspNetUserRoles ON employees.userSecId = AspNetUserRoles.UserId INNER JOIN
                         AspNetRoles ON AspNetUserRoles.RoleId = AspNetRoles.Id INNER JOIN
                         AspNetUsers ON employees.userSecId = AspNetUsers.Id AND AspNetUserRoles.UserId = AspNetUsers.Id
	where( @employeeName is null or employeeName like '%' + @employeeName + '%')
	AND (AspNetUserRoles.RoleId = @RoleId)
	AND employees.isActive =@isActive
	end
	


END

GO

