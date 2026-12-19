






CREATE PROCEDURE [dbo].[BE_Outlet_SelectAll]
AS
	SET NOCOUNT ON;
SELECT        chains.chainName, outlets.*, outletTypes.outletTypeName
FROM            outlets INNER JOIN
                         chains ON outlets.chainId = chains.chainId INNER JOIN
                         outletTypes ON outlets.outletTypeId = outletTypes.outletTypeId

GO

